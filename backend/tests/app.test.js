import request from "supertest";
import { beforeEach, describe, expect, it, vi } from "vitest";

const queryMock = vi.fn();
const pingDbMock = vi.fn();
const deleteFileByKeyMock = vi.fn();
const generatePresignedGetUrlMock = vi.fn();
const uploadFileMock = vi.fn();

vi.mock("../configs/db.js", () => ({
  default: {
    query: (...args) => queryMock(...args),
    getConnection: vi.fn((callback) => callback(null, { release: vi.fn() })),
    on: vi.fn(),
  },
  pingDb: pingDbMock,
}));

vi.mock("../configs/logger.js", () => ({
  logger: {
    error: vi.fn(),
    warn: vi.fn(),
    info: vi.fn(),
    fatal: vi.fn(),
    flush: vi.fn((callback) => callback?.()),
  },
  httpLogger: (_req, _res, next) => next(),
  createLogger: vi.fn(),
}));

vi.mock("../services/s3Service.js", () => ({
  deleteFileByKey: (...args) => deleteFileByKeyMock(...args),
  generatePresignedGetUrl: (...args) => generatePresignedGetUrlMock(...args),
  uploadFile: (...args) => uploadFileMock(...args),
}));

const { default: app } = await import("../app.js");

describe("backend API", () => {
  beforeEach(() => {
    process.env.S3_PREFIX_AUTHORS = "authors";
    process.env.S3_PREFIX_BOOKS = "books";
    pingDbMock.mockReset();
    queryMock.mockReset();
    deleteFileByKeyMock.mockReset();
    generatePresignedGetUrlMock.mockReset();
    uploadFileMock.mockReset();
    generatePresignedGetUrlMock.mockImplementation(async (objectKey) =>
      objectKey ? `https://signed.example/${objectKey}` : null
    );
  });

  it("returns 200 on /health when the database responds", async () => {
    pingDbMock.mockResolvedValue(true);

    const response = await request(app).get("/health");

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: "ok" });
  });

  it("returns 503 on /health when the database is unavailable", async () => {
    pingDbMock.mockRejectedValue(new Error("database unavailable"));

    const response = await request(app).get("/health");

    expect(response.status).toBe(503);
    expect(response.body).toEqual({
      status: "error",
      message: "Database unavailable",
    });
  });

  it("returns authors with formatted dates and signed image URLs", async () => {
    queryMock.mockImplementation((sql, params, callback) => {
      callback(null, [
        {
          id: 3,
          name: "Jane Austen",
          birthday: "1775-12-16T00:00:00.000Z",
          bio: "Author",
          imageUrl: "authors/jane-austen.png",
          createdAt: "2024-05-29T00:00:00.000Z",
          updatedAt: "2024-05-29T00:00:00.000Z",
        },
      ]);
    });

    const response = await request(app).get("/api/authors");

    expect(response.status).toBe(200);
    expect(response.body.authors).toEqual([
      {
        id: 3,
        name: "Jane Austen",
        birthday: "1775-12-16",
        bio: "Author",
        imageKey: "authors/jane-austen.png",
        imageUrl: "https://signed.example/authors/jane-austen.png",
        createdAt: "2024-05-29",
        updatedAt: "2024-05-29",
      },
    ]);
  });

  it("validates book payloads before touching the database", async () => {
    const response = await request(app).post("/api/books").send({
      title: " ",
      description: "",
      releaseDate: "bad-date",
      pages: 0,
      author: 0,
    });

    expect(response.status).toBe(400);
    expect(response.body.message).toContain("title is required");
    expect(response.body.message).toContain(
      "releaseDate must be a valid date in YYYY-MM-DD format"
    );
    expect(response.body.message).toContain("pages must be a positive integer");
    expect(response.body.message).toContain("author is required");
    expect(queryMock).not.toHaveBeenCalled();
  });

  it("returns 404 when creating a book for an unknown author", async () => {
    queryMock.mockImplementation((sql, params, callback) => {
      if (sql.includes("SELECT id FROM author")) {
        callback(null, []);
        return;
      }

      callback(new Error(`Unexpected query: ${sql}`));
    });

    const response = await request(app).post("/api/books").send({
      title: "Pride and Prejudice",
      description: "Novel",
      releaseDate: "1813-01-28",
      pages: 224,
      author: 999,
    });

    expect(response.status).toBe(404);
    expect(response.body).toEqual({ message: "Author not found." });
  });

  it("creates an author with an uploaded image key and returns a signed URL", async () => {
    uploadFileMock.mockResolvedValue("authors/jane-austen.png");
    queryMock.mockImplementation((sql, params, callback) => {
      if (sql.startsWith("INSERT INTO author")) {
        expect(params).toEqual([
          "Jane Austen",
          "1775-12-16",
          "English novelist",
          "authors/jane-austen.png",
        ]);
        callback(null, { insertId: 3 });
        return;
      }

      if (sql === "SELECT * FROM author") {
        callback(null, [
          {
            id: 3,
            name: "Jane Austen",
            birthday: "1775-12-16",
            bio: "English novelist",
            imageUrl: "authors/jane-austen.png",
            createdAt: "2024-05-29",
            updatedAt: "2024-05-29",
          },
        ]);
        return;
      }

      callback(new Error(`Unexpected query: ${sql}`));
    });

    const response = await request(app)
      .post("/api/authors")
      .field("name", "Jane Austen")
      .field("birthday", "1775-12-16")
      .field("bio", "English novelist")
      .attach("image", Buffer.from("fake-image"), {
        filename: "jane-austen.png",
        contentType: "image/png",
      });

    expect(response.status).toBe(201);
    expect(uploadFileMock).toHaveBeenCalledWith(
      expect.objectContaining({
        prefix: "authors",
        file: expect.objectContaining({
          originalname: "jane-austen.png",
          mimetype: "image/png",
        }),
      })
    );
    expect(response.body.authors[0]).toMatchObject({
      imageKey: "authors/jane-austen.png",
      imageUrl: "https://signed.example/authors/jane-austen.png",
    });
  });

  it("creates a book without an image", async () => {
    queryMock.mockImplementation((sql, params, callback) => {
      if (sql.includes("SELECT id FROM author")) {
        callback(null, [{ id: 3 }]);
        return;
      }

      if (sql.startsWith("INSERT INTO book")) {
        expect(params).toEqual([
          "Pride and Prejudice",
          "1813-01-28",
          "Novel",
          224,
          null,
          3,
        ]);
        callback(null, { insertId: 4 });
        return;
      }

      if (sql.includes("FROM book b INNER JOIN author")) {
        callback(null, [
          {
            id: 4,
            title: "Pride and Prejudice",
            releaseDate: "1813-01-28",
            description: "Novel",
            pages: 224,
            imageUrl: null,
            createdAt: "2024-05-29",
            updatedAt: "2024-05-29",
            authorId: 3,
            name: "Jane Austen",
            birthday: "1775-12-16",
            bio: "English novelist",
            authorImageUrl: null,
          },
        ]);
        return;
      }

      callback(new Error(`Unexpected query: ${sql}`));
    });

    const response = await request(app).post("/api/books").send({
      title: "Pride and Prejudice",
      description: "Novel",
      releaseDate: "1813-01-28",
      pages: 224,
      author: 3,
    });

    expect(response.status).toBe(201);
    expect(uploadFileMock).not.toHaveBeenCalled();
    expect(response.body.books[0]).toMatchObject({
      imageKey: null,
      imageUrl: null,
    });
  });

  it("updates an author without a new image and keeps the existing image key", async () => {
    queryMock.mockImplementation((sql, params, callback) => {
      if (sql.startsWith("SELECT imageUrl FROM author")) {
        callback(null, [{ imageUrl: "authors/existing.png" }]);
        return;
      }

      if (sql.startsWith("UPDATE author SET")) {
        expect(sql).not.toContain("imageUrl = ?");
        expect(params).toEqual([
          "Jane Austen",
          "1775-12-16",
          "Updated bio",
          "3",
        ]);
        callback(null, { affectedRows: 1 });
        return;
      }

      if (sql === "SELECT * FROM author") {
        callback(null, [
          {
            id: 3,
            name: "Jane Austen",
            birthday: "1775-12-16",
            bio: "Updated bio",
            imageUrl: "authors/existing.png",
            createdAt: "2024-05-29",
            updatedAt: "2024-05-30",
          },
        ]);
        return;
      }

      callback(new Error(`Unexpected query: ${sql}`));
    });

    const response = await request(app).put("/api/authors/3").send({
      name: "Jane Austen",
      birthday: "1775-12-16",
      bio: "Updated bio",
    });

    expect(response.status).toBe(200);
    expect(uploadFileMock).not.toHaveBeenCalled();
    expect(deleteFileByKeyMock).not.toHaveBeenCalled();
    expect(response.body.authors[0]).toMatchObject({
      imageKey: "authors/existing.png",
      imageUrl: "https://signed.example/authors/existing.png",
    });
  });

  it("rejects non-image uploads with a clean 400 response", async () => {
    const response = await request(app)
      .post("/api/authors")
      .field("name", "Jane Austen")
      .field("birthday", "1775-12-16")
      .field("bio", "English novelist")
      .attach("image", Buffer.from("not-image"), {
        filename: "notes.txt",
        contentType: "text/plain",
      });

    expect(response.status).toBe(400);
    expect(response.body).toEqual({
      message: "Only image files are allowed.",
    });
    expect(queryMock).not.toHaveBeenCalled();
  });

  it("rejects too-large image uploads with a clean 400 response", async () => {
    const response = await request(app)
      .post("/api/authors")
      .field("name", "Jane Austen")
      .field("birthday", "1775-12-16")
      .field("bio", "English novelist")
      .attach("image", Buffer.alloc(5 * 1024 * 1024 + 1), {
        filename: "large.png",
        contentType: "image/png",
      });

    expect(response.status).toBe(400);
    expect(response.body).toEqual({
      message: "Image file must be 5MB or smaller.",
    });
    expect(queryMock).not.toHaveBeenCalled();
  });

  it("blocks author deletion while books are still assigned", async () => {
    queryMock.mockImplementation((sql, params, callback) => {
      if (sql.startsWith("SELECT imageUrl FROM author")) {
        callback(null, [{ imageUrl: null }]);
        return;
      }

      if (sql.includes("COUNT(*) AS total FROM book")) {
        callback(null, [{ total: 2 }]);
        return;
      }

      callback(new Error(`Unexpected query: ${sql}`));
    });

    const response = await request(app).delete("/api/authors/3");

    expect(response.status).toBe(409);
    expect(response.body).toEqual({
      message:
        "Author still has books assigned. Delete or reassign those books first.",
    });
  });
});
