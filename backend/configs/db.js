import "dotenv/config";
import mysql from "mysql2";
import { logger } from "./logger.js";
import { getDbConfigFromSecretsManager } from "./secrets.js";

const secretDbConfig = await getDbConfigFromSecretsManager();

const dbConfig = {
   host: secretDbConfig?.host || process.env.DB_HOST || "127.0.0.1",
   port: secretDbConfig?.port || Number(process.env.DB_PORT) || 3306,
   user: secretDbConfig?.user || process.env.DB_USER,
   password: secretDbConfig?.password || process.env.DB_PASSWORD,
   database: secretDbConfig?.database || process.env.DB_NAME,
   connectionLimit:
      secretDbConfig?.connectionLimit || Number(process.env.DB_CONN_LIMIT) || 10,
};

const db = mysql.createPool(dbConfig);

export const pingDb = async () =>
   new Promise((resolve, reject) => {
      db.query("SELECT 1", (err) => {
         if (err) {
            reject(err);
            return;
         }

         resolve(true);
      });
   });

db.getConnection((err, connection) => {
   if (err) {
      logger.error({ err }, "MySQL connection failed");

      return;
   }
   connection.release();
   logger.info(
      { host: dbConfig.host, database: dbConfig.database, user: dbConfig.user },
      "MySQL pool connected"
   );
});

db.on("error", (err) => {
   logger.error({ err }, "MySQL pool error");
});

export default db;
