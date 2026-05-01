import db from "../configs/db.js";
import { logger } from "../configs/logger.js";
import multer from "multer";
import {
   deleteFileByKey,
   generatePresignedGetUrl,
   uploadFile,
} from "../services/s3Service.js";

function BooksController() { }

const getQuery = `SELECT b.id as id, b.title as title, b.releaseDate as releaseDate, b.description as description, b.pages as pages, b.imageUrl as imageUrl,
 b.createdAt as createdAt, b.updatedAt as updatedAt, a.id as authorId, a.name as name, a.birthday as birthday, a.bio as bio, a.imageUrl as authorImageUrl FROM book b INNER JOIN author a on b.authorId = a.id`;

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

const normalizeBookPayload = (body = {}) => ({
   title: toTrimmedString(body.title),
   description: toTrimmedString(body.description),
   releaseDate: toTrimmedString(body.releaseDate),
   pages: Number.parseInt(body.pages, 10),
   authorId: Number.parseInt(body.author, 10),
});

const validateBookPayload = (payload) => {
   const errors = [];

   if (!payload.title) {
      errors.push("title is required");
   }

   if (!payload.description) {
      errors.push("description is required");
   }

   if (
      !payload.releaseDate ||
      !/^\d{4}-\d{2}-\d{2}$/.test(payload.releaseDate) ||
      Number.isNaN(new Date(payload.releaseDate).getTime())
   ) {
      errors.push("releaseDate must be a valid date in YYYY-MM-DD format");
   }

   if (!Number.isInteger(payload.pages) || payload.pages <= 0) {
      errors.push("pages must be a positive integer");
   }

   if (!Number.isInteger(payload.authorId) || payload.authorId <= 0) {
      errors.push("author is required");
   }

   return errors;
};

const authorExists = async (authorId) => {
   const rows = await queryAsync("SELECT id FROM author WHERE id = ? LIMIT 1", [
      authorId,
   ]);

   return rows.length > 0;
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

const getBooksForResponse = async () => {
   const books = await queryAsync(getQuery);
   return Promise.all(books.map(toBookDto));
};

const toBookDto = async (book) => ({
   ...book,
   imageKey: book.imageUrl || null,
   imageUrl: await getSignedUrlSafely(book.imageUrl, {
      entity: "book",
      id: book.id,
   }),
   authorImageKey: book.authorImageUrl || null,
   authorImageUrl: await getSignedUrlSafely(book.authorImageUrl, {
      entity: "author",
      id: book.authorId,
   }),
   releaseDate: formatDate(book.releaseDate),
   birthday: formatDate(book.birthday),
   createdAt: formatDate(book.createdAt),
   updatedAt: formatDate(book.updatedAt),
});

BooksController.prototype.get = async (req, res) => {
   try {
      const booksWithSignedUrl = await getBooksForResponse();

      res.status(200).json({ books: booksWithSignedUrl });
   } catch (error) {
      logger.error({ err: error }, "Unable to fetch books");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

BooksController.prototype.create = async (req, res) => {
   let didPersist = false;
   let imageKey = null;

   try {
      const payload = normalizeBookPayload(req.body);
      const validationErrors = validateBookPayload(payload);

      if (validationErrors.length > 0) {
         return res.status(400).json({
            message: validationErrors.join(". "),
         });
      }

      if (!(await authorExists(payload.authorId))) {
         return res.status(404).json({
            message: "Author not found.",
         });
      }

      if (req.file) {
         try {
            imageKey = await uploadFile({
               file: req.file,
               prefix: process.env.S3_PREFIX_BOOKS,
            });
         } catch (error) {
            logger.error({ err: error }, "Error uploading book image");
            return res.status(500).json({
               message: "Error uploading image",
            });
         }
      }

      await queryAsync(
         "INSERT INTO book (title, releaseDate, description, pages, imageUrl, authorId, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, CURRENT_DATE, CURRENT_DATE)",
         [
            payload.title,
            payload.releaseDate,
            payload.description,
            payload.pages,
            imageKey,
            payload.authorId,
         ]
      );
      didPersist = true;

      const booksWithSignedUrl = await getBooksForResponse();

      return res.status(201).json({
         message: "Book created successfully!",
         books: booksWithSignedUrl,
      });
   } catch (error) {
      if (!didPersist) {
         await deleteFileQuietly(imageKey, {
            action: "rollbackCreateBook",
         });
      }

      logger.error({ err: error }, "Unable to create book");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

BooksController.prototype.update = async (req, res) => {
   let didPersist = false;
   let imageKey = null;

   try {
      const bookId = req.params.id;
      const payload = normalizeBookPayload(req.body);
      const validationErrors = validateBookPayload(payload);

      if (validationErrors.length > 0) {
         return res.status(400).json({
            message: validationErrors.join(". "),
         });
      }

      const rows = await queryAsync("SELECT imageUrl FROM book WHERE id = ?", [
         bookId,
      ]);

      if (!rows.length) {
         return res.status(404).json({ message: "Book not found." });
      }

      const currentImageKey = rows[0].imageUrl;

      if (!(await authorExists(payload.authorId))) {
         return res.status(404).json({
            message: "Author not found.",
         });
      }

      if (req.file) {
         try {
            imageKey = await uploadFile({
               file: req.file,
               prefix: process.env.S3_PREFIX_BOOKS,
            });
         } catch (error) {
            logger.error({ err: error }, "Error uploading book image");
            return res.status(500).json({
               message: "Error uploading image",
            });
         }
      }

      let query = "UPDATE book SET title = ?, releaseDate = ?, description = ?, pages = ?, authorId = ?, updatedAt = CURRENT_DATE";
      let params = [
         payload.title,
         payload.releaseDate,
         payload.description,
         payload.pages,
         payload.authorId,
      ];

      if (imageKey) {
         query += ", imageUrl = ?";
         params.push(imageKey);
      }

      query += " WHERE id = ?";
      params.push(bookId);

      await queryAsync(query, params);
      didPersist = true;

      if (imageKey && currentImageKey) {
         await deleteFileQuietly(currentImageKey, {
            action: "cleanupOldBookImage",
            bookId,
         });
      }

      const booksWithSignedUrl = await getBooksForResponse();

      return res.status(200).json({
         message: "Book updated successfully!",
         books: booksWithSignedUrl,
      });
   } catch (error) {
      if (!didPersist) {
         await deleteFileQuietly(imageKey, {
            action: "rollbackUpdateBook",
         });
      }

      logger.error({ err: error }, "Unable to update book");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

BooksController.prototype.delete = async (req, res) => {
   try {
      const bookId = req.params.id;
      const rows = await queryAsync("SELECT imageUrl FROM book WHERE id = ?", [
         bookId,
      ]);

      if (!rows.length) {
         return res.status(404).json({ message: "Book not found." });
      }

      const currentImageKey = rows[0].imageUrl;

      await queryAsync("DELETE FROM book WHERE id = ?", [bookId]);
      await deleteFileQuietly(currentImageKey, {
         action: "cleanupDeletedBookImage",
         bookId,
      });

      const booksWithSignedUrl = await getBooksForResponse();

      return res.status(200).json({
         message: "Book deleted successfully!",
         books: booksWithSignedUrl,
      });
   } catch (error) {
      logger.error({ err: error }, "Unable to delete book");
      res.status(500).json({
         message: "Something unexpected has happened. Please try again later.",
      });
   }
};

export default new BooksController();
export { upload };
