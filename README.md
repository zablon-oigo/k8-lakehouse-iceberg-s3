# Building a Unified Enterprise Lakehouse on Kubernetes


![Java](https://img.shields.io/badge/Java-17-orange?logo=openjdk&logoColor=white)
![Maven](https://img.shields.io/badge/Maven-3.8+-C71A36?logo=apachemaven&logoColor=white)
![Apache Spark](https://img.shields.io/badge/Apache%20Spark-3.5.3-E25A1C?logo=apachespark&logoColor=white)
![Apache Iceberg](https://img.shields.io/badge/Apache%20Iceberg-1.6.1-1B6AC9?logo=apache&logoColor=white)
![Project Nessie](https://img.shields.io/badge/Project%20Nessie-Catalog-6A5ACD)
![RustFS](https://img.shields.io/badge/RustFS-S3%20Storage-orange)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Database-336791?logo=postgresql&logoColor=white)
![Trino](https://img.shields.io/badge/Trino-SQL%20Engine-DD00A1?logo=trino&logoColor=white)
![Apache Superset](https://img.shields.io/badge/Apache%20Superset-BI-20A6C9?logo=apachesuperset&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-Orchestration-326CE5?logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Containers-2496ED?logo=docker&logoColor=white)
![Helm](https://img.shields.io/badge/Helm-Deployment-0F1689?logo=helm&logoColor=white)
![Build Status](https://github.com/zablon-oigo/k8-lakehouse-iceberg-s3/actions/workflows/yaml-lint.yaml/badge.svg)
![Build Status](https://github.com/zablon-oigo/k8-lakehouse-iceberg-s3/actions/workflows/build-spark-image.yaml/badge.svg)


This project demonstrates how to build a unified enterprise lakehouse on Kubernetes, bringing together operational data, distributed processing, open table formats, metadata management, federated SQL and business intelligence.

PostgreSQL serves as the operational data source, while Apache Spark handles data ingestion and processing. Processed datasets are stored in S3-compatible object storage using Apache Iceberg, providing an open table format for analytical workloads.

Project Nessie manages the Iceberg catalog, introducing Git-inspired data versioning through branches, tags and commits. Trino provides a federated SQL query layer, allowing analysts to access and combine datasets across different sources without requiring all data to be physically consolidated.

Apache Superset provides the visualization and reporting layer, making analytical datasets accessible through interactive dashboards.

## Architecture Diagram
<img width="1688" height="514" alt="lkh excalidraw" src="https://github.com/user-attachments/assets/09941377-1a21-4336-96cf-5bf4bd221a06" />


## Project Setup

### 1. Create the Kubernetes Cluster

Create a multi-node Kind cluster:

```bash
kind create cluster --name lakehouse --config kind-multi-node.yaml
```

### 2. Create Kubernetes Namespaces

Deploy the namespaces used to isolate the platform components:

```bash
kubectl apply -f namespaces.yaml
```

### 3. Initialize PostgreSQL Configuration

Generate the ConfigMap containing the database initialization scripts:

```bash
kubectl create configmap postgresql-init \
  -n db \
  --from-file=init.sql=postgresql/init.sql \
  --from-file=run-init.sql=postgresql/run-init.sql \
  --from-file=nessie-role.sql=postgresql/nessie-role.sql \
  --from-file=superset-role.sql=postgresql/superset-role.sql \
  --dry-run=client -o yaml > postgresql/configmap.yaml
```

### 4. Deploy the Operational Database

Apply the PostgreSQL manifests:

```bash
kubectl apply -f postgresql/
```

Wait for PostgreSQL to become ready:

```bash
kubectl rollout status statefulset/postgresql -n db
```

Verify the deployed resources:

```bash
kubectl get all -n db
```

Check database initialization logs:

```bash
kubectl logs job/postgresql-init -n db
```

Verify persistent storage:

```bash
kubectl get pvc -n db
```

### Verify Database Initialization

The initialization scripts are designed to be idempotent, allowing them to execute repeatedly without duplicating existing database objects or demo data.

To verify this behavior, delete the completed initialization Job:

```bash
kubectl delete job postgresql-init -n db
```

Recreate it:

```bash
kubectl apply -f postgresql/postgresql-job.yaml
```

Inspect the initialization logs:

```bash
kubectl logs job/postgresql-init -n db
```

### Connect to PostgreSQL

Access the database using the PostgreSQL client pod:

```bash
kubectl exec -it postgresql-client -n db -- \
  psql -h postgresql.db.svc.cluster.local \
  -p 5432 \
  -U admin \
  -d fashion
```

## Object Storage

### 5. Deploy RustFS

RustFS provides S3-compatible object storage for the lakehouse.

Deploy the storage components:

```bash
kubectl apply -f storage/
```

The storage layer provides the object storage location used by Iceberg tables.

### Verify Object Storage

List available S3 buckets:

```bash
AWS_ACCESS_KEY_ID=admin \
AWS_SECRET_ACCESS_KEY=password \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url http://localhost:32094 s3 ls
```

Inspect objects stored in the warehouse bucket:

```bash
AWS_ACCESS_KEY_ID=admin \
AWS_SECRET_ACCESS_KEY=password \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url http://localhost:32094 \
s3 ls s3://warehouse/ --recursive
```

## Data Processing and Table Management

### 6. Deploy the Apache Spark Operator

Install the Spark Kubernetes Operator using Helm:

```bash
helm upgrade --install spark-operator spark-operator/spark-operator \
  --namespace spark-operator \
  --create-namespace \
  --version 2.6.1 \
  --set 'spark.jobNamespaces={spark-apps}' \
  --wait
```

The operator manages Spark workloads running on Kubernetes through SparkApplication custom resources.

### Run the Spark Application

Deploy the Spark application:

```bash
kubectl apply -f spark/
```

Monitor the application:

```bash
kubectl get sparkapplications -n spark-apps
```

Inspect driver logs:

```bash
kubectl logs -f spark-apps-driver -n spark-apps
```

Spark connects to PostgreSQL, processes the source data and writes analytical datasets to the Iceberg warehouse hosted on RustFS.

## Catalog and Metadata Management

### 7. Deploy Project Nessie

Project Nessie provides catalog management and Git-inspired version control for Iceberg tables.

Add the Nessie Helm repository:

```bash
helm repo add nessie https://charts.projectnessie.org
helm repo update
```

Deploy Nessie:

```bash
helm upgrade --install nessie nessie/nessie \
  --namespace catalog \
  --create-namespace \
  --version 0.110.1 \
  -f catalog/nessie.yaml \
  --wait
```

### Verify Nessie

Check the Nessie API configuration:

```bash
curl http://localhost:31120/api/v2/config | jq
```

Access the Nessie web interface:

```text
http://localhost:31120/
```

### Explore the Nessie Catalog

Start the Nessie CLI:

```bash
kubectl exec -it deployment/nessie-client -n catalog -- \
  java -jar /nessie-cli.jar
```

Connect to the Nessie REST API:

```sql
CONNECT TO http://nessie.catalog.svc.cluster.local:19120/api/v2;
```

List catalog references:

```sql
LIST REFERENCES;
```

Inspect the main reference:

```sql
SHOW REFERENCE main;
```

Explore catalog commit history:

```sql
SHOW LOG;
```

## Federated Querying and Analytics

### 8. Deploy Trino

Trino provides the SQL query layer for accessing Iceberg tables and other configured data sources.

Deploy Trino using Helm:

```bash
helm upgrade --install trino trino/trino \
  -f trino/trino.yaml \
  --namespace query-engine \
  --create-namespace
```

Verify the deployment:

```bash
helm list -n query-engine
```

```bash
kubectl get pods -n query-engine
```

```bash
kubectl get svc -n query-engine
```

### Connect to Trino

Access the Trino CLI:

```bash
kubectl exec -it deployment/trino-cli -n query-engine -- bash
```

Connect to the Trino server:

```bash
trino --server http://trino:8080
```

### Explore Available Catalogs

List configured catalogs:

```sql
SHOW CATALOGS;
```

Inspect schemas in the Iceberg catalog:

```sql
SHOW SCHEMAS FROM iceberg;
```

List available tables:

```sql
SHOW TABLES FROM iceberg.sales;
```

Inspect the Iceberg table structure:

```sql
DESCRIBE iceberg.sales.fashion_sales;
```

Query the analytical dataset:

```sql
SELECT *
FROM iceberg.sales.fashion_sales
LIMIT 10;
```

At this stage, the processed datasets are accessible through Trino without directly interacting with the underlying object storage.

## Business Intelligence and Data Consumption

### 9. Deploy Apache Superset

Apache Superset provides the final consumption layer, allowing business users and analysts to explore datasets and build interactive dashboards.

Generate a secure application secret:

```bash
openssl rand -hex 32
```

Inspect the available Superset Operator chart version:

```bash
helm show chart \
  oci://ghcr.io/apache/superset-kubernetes-operator/charts/superset-operator
```

Install the Superset Kubernetes Operator:

```bash
helm install superset-operator \
  oci://ghcr.io/apache/superset-kubernetes-operator/charts/superset-operator \
  --version 0.4.0 \
  --namespace superset \
  --create-namespace
```

### Configure the Trino Connection

Once Superset is deployed, configure a database connection using the Trino SQLAlchemy URI:

**Connection Name:**

```text
Lakehouse Trino
```

**SQLAlchemy URI:**

```text
trino://superset@trino.query-engine.svc.cluster.local:8080/iceberg/sales
```

This connection allows Superset to query Iceberg datasets through Trino


### GitOps Deployment with Argo CD

Argo CD manages the lakehouse deployment through GitOps. Once the root Application is applied, it discovers and deploys the child Applications defined in the repository. This keeps the Kubernetes infrastructure declarative and synchronized with Git

### 1. Install Argo CD

Install Argo CD in the argocd namespace:

```bash
kubectl create namespace argocd

kubectl apply -n argocd \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

Wait for the Argo CD components to become ready:

```bash
kubectl get pods -n argocd -w
```

### 2. Access the Argo CD Dashboard

Forward the Argo CD API server to your local machine:

```bash
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

Retrieve the initial administrator password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

Open the dashboard:

```text
https://localhost:8080
```

Log in with:

- **Username:** admin
- **Password:** Retrieved from the previous command

### 3. Deploy the Lakehouse Applications

Apply the root Application:

```bash
kubectl apply -f argoCD/bootstrap/root-app.yaml
```

The root Application registers the child Applications and allows Argo CD to manage their deployment from the repository

Monitor synchronization and health:

```bash
kubectl get applications -n argocd
```

Check the deployed workloads:

```bash
kubectl get pods -A
```

Argo CD uses synchronization policies and sync waves to organize application deployment and resource ordering

### 4. Connect to Trino

Trino provides SQL access to the Iceberg tables stored in the lakehouse

To access the Trino CLI from inside the Kubernetes cluster

```bash
kubectl exec -it deployment/trino-cli -n query-engine -- bash
```

Connect to the Trino coordinator

```bash
trino --server http://trino-operator-trino.query-engine.svc.cluster.local:8080
```

Verify the available catalogs:

```sql
SHOW CATALOGS;
```

List schemas in the Iceberg catalog:

```sql
SHOW SCHEMAS FROM iceberg;
```

List tables in the sales schema:

```sql
SHOW TABLES FROM iceberg.sales;
```

### 5. Configure Superset to Use Trino

Superset connects to Trino through its internal Kubernetes Service DNS name

Use the following SQLAlchemy connection URI when configuring the Trino database in Superset

```text
trino://superset@trino-operator-trino.query-engine.svc.cluster.local:8080/iceberg/sales
```
#### ArgoCD UI

<img width="1909" height="986" alt="argo" src="https://github.com/user-attachments/assets/0ab2cebc-995d-48d1-9e17-47be49a8833c" />
