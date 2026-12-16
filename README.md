

Generate ConfigMap

```sh
kubectl create configmap postgresql-init \
  --namespace db \
  --from-file=init.sql=init.sql \
  --from-file=run-init.sql=run-init.sql \
  --dry-run=client -o yaml > configmap.yaml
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


```sh
kubectl port-forward -n db svc/rustfs 9001:9001
```