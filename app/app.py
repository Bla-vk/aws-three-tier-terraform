import json
import os
import socket

import boto3
import pymysql
from flask import Flask, jsonify, request

app = Flask(__name__)

DB_HOST = os.environ("DB_HOST")
DB_USER = os.environ("DB_USER")
DB_SECRET_ARN = os.environ("DB_SECRET_ARN")

_credentials = None
_table_ready = False

def get_db_credentials():
  """Read the database login from Secrets Manager once, then reuse it."""
  global _credentials
  if _credentials is None:
    client = boto3.client("secretsmanager")
    secret = client.get_secret_value(SecretId=DB_SECRET_ARN)
    _credentials = json.loads(secret["SecretString"])
  return _credentials

