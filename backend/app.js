import express from "express";
import cors from "cors";
import { pingDb } from "./configs/db.js";
import { httpLogger, logger } from "./configs/logger.js";
import routes from "./routes/index.js";

const app = express();

app.disable("x-powered-by");
app.use(httpLogger);
app.use(cors());
app.use(express.json());

app.get("/health", async (req, res) => {
   try {
      await pingDb();

      res.status(200).json({ status: "ok" });
   } catch (err) {
      logger.error({ err }, "Health check failed");
      res.status(503).json({
         status: "error",
         message: "Database unavailable",
      });
   }
});

app.use("/api", routes);

// log the error
app.use((err, req, res, next) => {
   logger.error(
      { err, req: { url: req.url, method: req.method } },
      "Unhandled error"
   );
   res.status(err.status || 500).json({
      error: err.message || "Internal Server Error",
   });
});

export default app;
