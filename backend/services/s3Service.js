import s3 from "../configs/s3.js";
import { v4 as uuidv4 } from "uuid";

const DEFAULT_SIGNED_URL_TTL_SECONDS = 900;

const getBucketName = () =>
   process.env.S3_BUCKET || process.env.S3_BUCKET_NAME || null;

const requireBucketName = () => {
   const bucketName = getBucketName();

   if (!bucketName) {
      throw new Error("S3 bucket is not configured");
   }

   return bucketName;
};

const getSignedUrlTtlSeconds = () => {
   const configuredTtl = Number(process.env.S3_PRESIGN_EXPIRES_SECONDS);

   if (Number.isFinite(configuredTtl) && configuredTtl > 0) {
      return configuredTtl;
   }

   return DEFAULT_SIGNED_URL_TTL_SECONDS;
};

const normalizePrefix = (prefix) => String(prefix || "").replace(/^\/+|\/+$/g, "");

const sanitizeFileName = (fileName) =>
   String(fileName || "file").replace(/[^a-zA-Z0-9._-]/g, "_");

const buildObjectKey = (prefix, originalName) => {
   const cleanedPrefix = normalizePrefix(prefix);
   const safeName = sanitizeFileName(originalName);
   const key = `${uuidv4()}-${safeName}`;

   if (!cleanedPrefix) {
      return key;
   }

   return `${cleanedPrefix}/${key}`;
};

export const uploadFile = async ({ file, prefix }) => {
   const bucketName = requireBucketName();
   const key = buildObjectKey(prefix, file.originalname);

   await s3
      .putObject({
         Bucket: bucketName,
         Key: key,
         Body: file.buffer,
         ContentType: file.mimetype,
      })
      .promise();

   return key;
};

export const generatePresignedGetUrl = async (
   objectKey,
   expiresIn = getSignedUrlTtlSeconds()
) => {
   if (!objectKey) {
      return null;
   }

   if (/^https?:\/\//i.test(objectKey)) {
      return objectKey;
   }

   const bucketName = requireBucketName();

   return s3.getSignedUrlPromise("getObject", {
      Bucket: bucketName,
      Key: objectKey,
      Expires: expiresIn,
   });
};

export const deleteFileByKey = async (objectKey) => {
   if (!objectKey) {
      return;
   }

   const bucketName = requireBucketName();

   await s3
      .deleteObject({
         Bucket: bucketName,
         Key: objectKey,
      })
      .promise();
};
