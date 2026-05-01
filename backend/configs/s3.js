import AWS from "aws-sdk";

const awsConfig = {
   region: process.env.AWS_REGION,
};

if (process.env.AWS_ACCESS_KEY_ID && process.env.AWS_SECRET_ACCESS_KEY) {
   awsConfig.accessKeyId = process.env.AWS_ACCESS_KEY_ID;
   awsConfig.secretAccessKey = process.env.AWS_SECRET_ACCESS_KEY;
}

AWS.config.update(awsConfig);

const s3 = new AWS.S3({ signatureVersion: "v4" });

export default s3;
