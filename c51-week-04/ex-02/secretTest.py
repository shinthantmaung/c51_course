# AFTER
import boto3, json

def get_db_credentials():
    client = boto3.client("secretsmanager", region_name="us-east-1")
    response = client.get_secret_value(SecretId="crunchlabs/ex02/primary-db")
    return json.loads(response["SecretString"])

print(get_db_credentials())

