import db from "../configs/db.js";
import { logger } from "../configs/logger.js";
import multer from "multer";
import {
   deleteFileByKey,
   generatePresignedGetUrl,
   uploadFile,
} from "../services/s3Service.js";

function AuthorsController() { }

const getQuery = "SELECT * FROM author";

const upload = multer({ storage: multer.memoryStorage() });

const queryAsync = (query, params = []) =>
   new Promise((resolve, reject) => {
      db.query(query, params, (err, rows) => {
         if (err) {
            reject(err);
            return;
         }
         resolve(rows);
      });
   });

const formatDate = (value) => {
   if (!value) {
      return null;
   }

   if (typeof value === "string" && /^\d{4}-\d{2}-\d{2}/.test(value)) {
      return value.slice(0, 10);
   }

   const date = new Date(value);

   if (Number.isNaN(date.getTime())) {
      return null;
   }

   return date.toISOString().slice(0, 10);
};

const toTrimmedString = (value) => String(value || "").trim();

const normalizeAuthorPayload = (body = {}) => ({
   name: toTrimmedString(body.name),
   birthday: toTrimmedString(body.birthday),
   bio: toTrimmedString(body.bio),
});

const validateAuthorPayload = (payload) => {
   const errors = [];

   if (!payload.name) {
      errors.push("name is required");
   }

   if (
      !payload.birthday ||
      !/^\d{4}-\d{2}-\d{2}$/.test(payload.birthday) ||
      Number.isNaN(new Date(payload.birthday).getTime())
   ) {
      errors.push("birthday must be a valid date in YYYY-MM-DD format");
   }

   if (!payload.bio) {
      errors.push("bio is required");
   }

   return errors;
};

const deleteFileQuietly = async (objectKey, context = {}) => {
   if (!objectKey) {
      return;
   }

   try {
      await deleteFileByKey(objectKey);
   } catch (err) {
      logger.warn({ err, objectKey, ...context }, "Unable to delete S3 object");
   }
};

const getSignedUrlSafely = async (objectKey, context = {}) => {
   try {
      return await generatePresignedGetUrl(objectKey);
   } catch (err) {
      logger.warn(
         { err, objectKey, ...context },
         "Unable to generate presigned URL"
      );
      return null;
   }
};

const getAuthorsForResponse = async () => {
   const authors = await queryAsync(getQuery);
   return Promise.all(authors.map(toAuthorDto));
};

const toAuthorDto = async (author) => ({
   ...author,
   imageKey: author.imageUrl || null,
   imageUrl: await getSignedUrlSafely(author.imageUrl, {
      entity: "author",
      id: author.id,
   }),
   birthday: formatDate(author.birthday),
   createdAt: formatDate(author.createdAt),
   updatedAt: formatDate(author.updatedAt),
});

AuthorsController.prototype.get = async (req, res) => {
   try {
      const authorsWithSignedUrl = await getAuthorsForResponse();

      res.status(200).json({ authors: authorsWithSignedUrl });
   } catch (error) {
      logger.error({ err: error }, "Unable to fetch authors");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

AuthorsController.prototype.create = async (req, res) => {
   let didPersist = false;
   let imageKey = null;

   try {
      const payload = normalizeAuthorPayload(req.body);
      const validationErrors = validateAuthorPayload(payload);

      if (validationErrors.length > 0) {
         return res.status(400).json({
            message: validationErrors.join(". "),
         });
      }

      if (req.file) {
         try {
            imageKey = await uploadFile({
               file: req.file,
               prefix: process.env.S3_PREFIX_AUTHORS,
            });
         } catch (error) {
            logger.error({ err: error }, "Error uploading author image");
            return res.status(500).json({
               message: "Error uploading image",
            });
         }
      }

      await queryAsync(
         "INSERT INTO author (name, birthday, bio, imageUrl, createdAt, updatedAt) VALUES (?, ?, ?, ?, CURRENT_DATE, CURRENT_DATE)",
         [payload.name, payload.birthday, payload.bio, imageKey]
      );
      didPersist = true;

      const authorsWithSignedUrl = await getAuthorsForResponse();

      return res.status(201).json({
         message: "Author created successfully!",
         authors: authorsWithSignedUrl,
      });
   } catch (error) {
      if (!didPersist) {
         await deleteFileQuietly(imageKey, {
            action: "rollbackCreateAuthor",
         });
      }

      logger.error({ err: error }, "Unable to create author");
      return res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

AuthorsController.prototype.update = async (req, res) => {
   let didPersist = false;
   let imageKey = null;

   try {
      const authorId = req.params.id;
      const payload = normalizeAuthorPayload(req.body);
      const validationErrors = validateAuthorPayload(payload);

      if (validationErrors.length > 0) {
         return res.status(400).json({
            message: validationErrors.join(". "),
         });
      }

      const rows = await queryAsync("SELECT imageUrl FROM author WHERE id = ?", [
         authorId,
      ]);

      if (!rows.length) {
         return res.status(404).json({ message: "Author not found." });
      }

      const currentImageKey = rows[0].imageUrl;

      if (req.file) {
         try {
            imageKey = await uploadFile({
               file: req.file,
               prefix: process.env.S3_PREFIX_AUTHORS,
            });
         } catch (error) {
            logger.error({ err: error }, "Error uploading author image");
            return res.status(500).json({
               message: "Error uploading image",
            });
         }
      }

      let query = `UPDATE author SET name = ?, birthday = ?, bio = ?, updatedAt = CURRENT_DATE`;
      let params = [payload.name, payload.birthday, payload.bio];

      if (imageKey) {
         query += `, imageUrl = ?`;
         params.push(imageKey);
      }

      query += ` WHERE id = ?`;
      params.push(authorId);

      await queryAsync(query, params);
      didPersist = true;

      if (imageKey && currentImageKey) {
         await deleteFileQuietly(currentImageKey, {
            action: "cleanupOldAuthorImage",
            authorId,
         });
      }

      const authorsWithSignedUrl = await getAuthorsForResponse();

      return res.status(200).json({
         message: "Author updated successfully!",
         authors: authorsWithSignedUrl,
      });
   } catch (error) {
      if (!didPersist) {
         await deleteFileQuietly(imageKey, {
            action: "rollbackUpdateAuthor",
         });
      }

      logger.error({ err: error }, "Unable to update author");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

AuthorsController.prototype.delete = async (req, res) => {
   try {
      const authorId = req.params.id;
      const rows = await queryAsync("SELECT imageUrl FROM author WHERE id = ?", [
         authorId,
      ]);

      if (!rows.length) {
         return res.status(404).json({ message: "Author not found." });
      }

      const currentImageKey = rows[0].imageUrl;

      const bookCountRows = await queryAsync(
         "SELECT COUNT(*) AS total FROM book WHERE authorId = ?",
         [authorId]
      );

      if (Number(bookCountRows[0]?.total || 0) > 0) {
         return res.status(409).json({
            message:
               "Author still has books assigned. Delete or reassign those books first.",
         });
      }

      await queryAsync("DELETE FROM author WHERE id = ?", [authorId]);
      await deleteFileQuietly(currentImageKey, {
         action: "cleanupDeletedAuthorImage",
         authorId,
      });

      const authorsWithSignedUrl = await getAuthorsForResponse();

      return res.status(200).json({
         message: "Author deleted successfully!",
         authors: authorsWithSignedUrl,
      });
   } catch (error) {
      logger.error({ err: error }, "Unable to delete author");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

export default new AuthorsController();
export { upload };
