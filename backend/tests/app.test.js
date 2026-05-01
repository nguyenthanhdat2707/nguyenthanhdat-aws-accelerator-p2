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
