import mlflow
import os

# 1. Point to your NEW EC2 Public IP
TRACKING_SERVER_HOST = "65.0.94.79"
mlflow.set_tracking_uri(f"http://{TRACKING_SERVER_HOST}:5000")

# 2. Define the experiment name
# MLflow will automatically create this in the RDS database if it doesn't exist
mlflow.set_experiment("AWS-Production-Test")

def run_experiment():
    with mlflow.start_run(run_name="Initial-Connectivity-Check"):
        print(f"Tracking URI: {mlflow.get_tracking_uri()}")
        
        # Log Metadata (to RDS)
        mlflow.log_param("instance_type", "t4g.micro")
        mlflow.log_param("database", "postgres")
        
        # Log Metrics (to RDS)
        mlflow.log_metric("accuracy", 0.98)
        mlflow.log_metric("latency_ms", 45)
        
        # Log Artifact (to S3)
        with open("connection_test.txt", "w") as f:
            f.write("Successfully connected to S3 artifact store!")
        
        mlflow.log_artifact("connection_test.txt")
        
        print("Successfully logged to MLflow!")
        print(f"Check the UI: http://{TRACKING_SERVER_HOST}:5000")

if __name__ == "__main__":
    run_experiment()