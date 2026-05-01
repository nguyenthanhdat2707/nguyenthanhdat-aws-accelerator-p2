import AWS from "aws-sdk";
import { logger } from "./logger.js";

const secretsManager = new AWS.SecretsManager({
   region: process.env.AWS_REGION,
});

const readSecretObject = async (secretId) => {
   if (!secretId) {
      return null;
   }

   try {
      const secretValue = await secretsManager
         .getSecretValue({ SecretId: secretId })
         .promise();

      if (!secretValue.SecretString) {
         return null;
      }

      return JSON.parse(secretValue.SecretString);
   } catch (err) {
      logger.error({ err, secretId }, "Unable to read secret from Secrets Manager");
      return null;
   }
};

export const getDbConfigFromSecretsManager = async () => {
   const secretId = process.env.DB_SECRET_ARN || process.env.DB_SECRET_ID;
   const secret = await readSecretObject(secretId);

   if (!secret) {
      return null;
   }

   return {
      host: secret.DB_HOST || secret.host,
      port: Number(secret.DB_PORT || secret.port) || undefined,
      user: secret.DB_USER || secret.username || secret.user || secret.appuser,
      password: secret.DB_PASSWORD || secret.password,
      database: secret.DB_NAME || secret.database,
      connectionLimit:
         Number(secret.DB_CONN_LIMIT || secret.connectionLimit) || undefined,
   };
};
