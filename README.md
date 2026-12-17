

Generate ConfigMap

```sh
kubectl create configmap postgresql-init \
  -n db \
  --from-file=init.sql=postgresql/init.sql \
  --from-file=run-init.sql=postgresql/run-init.sql \
  --from-file=nessie-role.sql=postgresql/nessie-role.sql \
  --dry-run=client -o yaml > postgresql/configmap.yaml
```

### Deploy everything

Apply the manifests in this order:

```sh
kubectl apply -f namespace.yaml

kubectl apply -f postgresql-secret.yaml

kubectl apply -f configmap.yaml

kubectl apply -f service.yaml

kubectl apply -f postgresql-statefulset.yaml
```

Wait for PostgreSQL:

```sh
kubectl rollout status statefulset/postgresql -n db
```
Now create the Job:

```sh
kubectl apply -f postgresql-job.yaml

```

Check resources:
```sh
kubectl get all -n db
```

Check its status:

```sh
kubectl get jobs -n db
```
Check Logs:

```sh
kubectl logs job/postgresql-init -n db
```
Check Persistent Storage

```sh
kubectl get pvc -n db
```
Check Statefulset:
```sh
kubectl get statefulset -n db
```

### Test whether initialization is idempotent

Delete the completed job:
```sh
kubectl delete job postgresql-init -n db
```
Create it again:

```sh
kubectl apply -f postgresql-job.yaml
```

Check Logs:

```sh
kubectl logs job/postgresql-init -n db
```
Login to db 
```sh
kubectl exec -it postgresql-client -n db -- bash
```

Nessie Catalog Config


```sh
curl  http://localhost:31120/api/v2/config | jq
```
Web UI:
```sh
http://localhost:31120/
```

Nessie CLI

```sh
kubectl exec -it deployment/nessie-client -n catalog -- /bin/sh
ls -la /
```
> verify nessie cli jar 

```sh
kubectl exec -it deployment/nessie-client -n catalog -- java -jar /nessie-cli.jar
```
Connect to nessie server
```sh
CONNECT TO http://nessie.catalog.svc.cluster.local:19120/api/v2
```
Explore Catalog
```sh
LIST REFERENCES;
```
```sh
SHOW REFERENCE main;
```

```sh
SHOW LOG;
```

```sh
helm upgrade --install spark-operator spark-operator/spark-operator \
  --namespace spark-operator \
  --create-namespace \
  --version 2.6.1 \
  --set 'spark.jobNamespaces={spark-apps}' \
  --wait
```

```sh
helm repo add nessie https://charts.projectnessie.org
helm repo update
```

```sh
helm upgrade --install nessie nessie/nessie \
  --namespace catalog \
  --create-namespace \
  --version 0.110.1 \
  -f catalog/nessie.yaml \
  --wait
```




```sh
  kubectl exec -it postgresql-client -n db -- \
  psql -h postgresql.db.svc.cluster.local \
  -p 5432 \
  -U admin \
  -d fashion
```

```sh
kubectl logs -f spark-apps-driver -n spark-apps
```

```sh
AWS_ACCESS_KEY_ID=admin \
AWS_SECRET_ACCESS_KEY=password \
AWS_DEFAULT_REGION=us-east-1 \
aws --endpoint-url http://localhost:32094 s3 ls
```


Trino Config

```sh
helm upgrade --install trino trino/trino \
  -f trino/trino.yaml \
  --namespace query-engine \
  --create-namespace
```

```sh
helm list -n query-engine
```

```sh
kubectl get pods -n query-engine
```
```sh
kubectl get svc -n query-engine
```

```sh
kubectl exec -it deployment/trino-cli -n query-engine -- bash
```

```sh
trino --server http://trino:8080
```

```sh
SHOW CATALOGS;
```

```sh
SHOW SCHEMAS FROM iceberg;
```


```sh
SHOW TABLES FROM iceberg.sales;
```
```sh
DESCRIBE iceberg.sales.fashion_sales;
```

```sh
SELECT *
FROM iceberg.sales.fashion_sales
LIMIT 10;
```

Superset Config

```sh
openssl rand -hex 32
```

Check Published version

```sh
helm show chart \
  oci://ghcr.io/apache/superset-kubernetes-operator/charts/superset-operator
```
```sh
helm install superset-operator \
  oci://ghcr.io/apache/superset-kubernetes-operator/charts/superset-operator \
  --version 0.4.0 \
  --namespace superset-operator-system \
  --create-namespace
```
```sh
CREATE USER superset WITH PASSWORD 'password123';

CREATE DATABASE superset OWNER superset;
```
Name:
```sh
Lakehouse Trino
```

SQLAlchemy URI
```sh
trino://superset@trino.query-engine.svc.cluster.local:8080/iceberg/sales
```