import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const s3Mocks = vi.hoisted(() => ({
  deleteObject: vi.fn(),
  getSignedUrlPromise: vi.fn(),
  putObject: vi.fn(),
}));

vi.mock("../configs/s3.js", () => ({
  default: s3Mocks,
}));

vi.mock("uuid", () => ({
  v4: () => "test-uuid",
}));

const originalEnv = {
  S3_BUCKET: process.env.S3_BUCKET,
  S3_BUCKET_NAME: process.env.S3_BUCKET_NAME,
  S3_PRESIGN_EXPIRES_SECONDS: process.env.S3_PRESIGN_EXPIRES_SECONDS,
};

const restoreEnvValue = (name, value) => {
  if (value === undefined) {
    delete process.env[name];
    return;
  }

  process.env[name] = value;
};

const importS3Service = async () => {
  vi.resetModules();
  return import("../services/s3Service.js");
};

describe("s3Service", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    delete process.env.S3_BUCKET;
    delete process.env.S3_BUCKET_NAME;
    delete process.env.S3_PRESIGN_EXPIRES_SECONDS;
  });

  afterEach(() => {
    restoreEnvValue("S3_BUCKET", originalEnv.S3_BUCKET);
    restoreEnvValue("S3_BUCKET_NAME", originalEnv.S3_BUCKET_NAME);
    restoreEnvValue(
      "S3_PRESIGN_EXPIRES_SECONDS",
      originalEnv.S3_PRESIGN_EXPIRES_SECONDS
    );
  });

  it("throws a clear error when no bucket is configured", async () => {
    const { uploadFile } = await importS3Service();

    await expect(
      uploadFile({
        file: {
          originalname: "cover.png",
          buffer: Buffer.from("image"),
          mimetype: "image/png",
        },
        prefix: "books",
      })
    ).rejects.toThrow("S3 bucket is not configured");

    expect(s3Mocks.putObject).not.toHaveBeenCalled();
  });

  it("uses S3_BUCKET_NAME as a fallback bucket for uploads and signed URLs", async () => {
    process.env.S3_BUCKET_NAME = "legacy-upload-bucket";
    s3Mocks.putObject.mockReturnValue({
      promise: vi.fn().mockResolvedValue({}),
    });
    s3Mocks.getSignedUrlPromise.mockResolvedValue("https://signed.example/book");

    const { generatePresignedGetUrl, uploadFile } = await importS3Service();
    const key = await uploadFile({
      file: {
        originalname: "My Cover.png",
        buffer: Buffer.from("image"),
        mimetype: "image/png",
      },
      prefix: "books",
    });
    const signedUrl = await generatePresignedGetUrl(key);

    expect(key).toBe("books/test-uuid-My_Cover.png");
    expect(s3Mocks.putObject).toHaveBeenCalledWith({
      Bucket: "legacy-upload-bucket",
      Key: "books/test-uuid-My_Cover.png",
      Body: Buffer.from("image"),
      ContentType: "image/png",
    });
    expect(s3Mocks.getSignedUrlPromise).toHaveBeenCalledWith("getObject", {
      Bucket: "legacy-upload-bucket",
      Key: "books/test-uuid-My_Cover.png",
      Expires: 900,
    });
    expect(signedUrl).toBe("https://signed.example/book");
  });

  it("prefers S3_BUCKET over S3_BUCKET_NAME", async () => {
    process.env.S3_BUCKET = "primary-upload-bucket";
    process.env.S3_BUCKET_NAME = "legacy-upload-bucket";
    s3Mocks.deleteObject.mockReturnValue({
      promise: vi.fn().mockResolvedValue({}),
    });

    const { deleteFileByKey } = await importS3Service();
    await deleteFileByKey("authors/jane.png");

    expect(s3Mocks.deleteObject).toHaveBeenCalledWith({
      Bucket: "primary-upload-bucket",
      Key: "authors/jane.png",
    });
  });
});
