# MLflow Tracking Server on AWS 🚀

This repository contains the **Infrastructure as Code (Terraform)** and **Python client code** required to deploy and utilize a persistent, production-ready MLflow Tracking Server on AWS.

## 🏗️ Architecture Overview

* **Tracking Server (EC2):** Amazon Linux 2023 instance running MLflow as a systemd service.
* **Backend Store (RDS Postgres):** Managed PostgreSQL for experiment metadata.
* **Artifact Store (S3):** Storage for models, plots, and data files.

## 📋 Prerequisites

1. **Terraform CLI** & **AWS CLI** installed.
2. **SSH Key:** Generate in root: `ssh-keygen -t rsa -b 4096 -f mlflow-key`

## 🔑 Accessing the Server (SSH)

1. **Set Key Permissions:** `chmod 400 mlflow-key`
2. **Connect:** `ssh -i mlflow-key ec2-user@<EC2_PUBLIC_IP>`

## 🕹️ Deployment
```bash
terraform init
terraform apply
```

## 🧪 Logging Experiments
Update your script with the tracking URL:
```python
import mlflow
mlflow.set_tracking_uri("http://<IP>:5000")
```

## 🧹 Cleanup
```bash
terraform destroy
```