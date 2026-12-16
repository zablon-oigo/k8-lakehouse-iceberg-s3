package demo;

import java.util.Properties;
import org.apache.spark.sql.Dataset;
import org.apache.spark.sql.Row;
import org.apache.spark.sql.SparkSession;

public class App {
    public static void main(String[] args) {
        SparkSession spark = SparkSession.builder()
            .appName("Lakehouse-pipeline")
            .master("local[*]")
            // Nessie
            .config("spark.sql.catalog.nessie", "org.apache.iceberg.spark.SparkCatalog")
            .config("spark.sql.catalog.nessie.uri", "http://nessie.catalog.svc.cluster.local:19120/api/v2")
            .config("spark.sql.catalog.nessie.ref", "main")
            .config("spark.sql.catalog.nessie.authentication.type", "NONE")
            .config("spark.sql.catalog.nessie.catalog-impl", "org.apache.iceberg.nessie.NessieCatalog")
            // Iceberg RustFS
            .config("spark.sql.catalog.nessie.warehouse", "s3://warehouse/")
            .config("spark.sql.catalog.nessie.io-impl", "org.apache.iceberg.aws.s3.S3FileIO")
            .config("spark.sql.catalog.nessie.s3.endpoint", System.getenv("RUSTFS_ENDPOINT"))
            .config("spark.sql.catalog.nessie.s3.access-key-id", System.getenv("RUSTFS_ACCESS_KEY"))
            .config("spark.sql.catalog.nessie.s3.secret-access-key", System.getenv("RUSTFS_SECRET_KEY"))
            .config("spark.sql.catalog.nessie.s3.path-style-access", "true")
            // Extensions
            .config("spark.sql.extensions",
                    "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions,"
                    + "org.projectnessie.spark.extensions.NessieSparkSessionExtensions")
            .getOrCreate();

        spark.sparkContext().setLogLevel("WARN");

        String jdbcUrl = "jdbc:postgresql://postgres.db.svc.cluster.local:5432/demo";
        Properties props = new Properties();
        props.setProperty("user", System.getenv("POSTGRES_USER"));
        props.setProperty("password", System.getenv("POSTGRES_PASSWORD"));
        props.setProperty("driver", "org.postgresql.Driver");

        Dataset<Row> salesDf = spark.read().jdbc(jdbcUrl, "fashion_sales", props);
        System.out.println("Data from PostgreSQL:");
        salesDf.show(10, false);

        spark.sql("CREATE NAMESPACE IF NOT EXISTS nessie.sales");

        salesDf.writeTo("nessie.sales.fashion_sales").createOrReplace();

        Dataset<Row> icebergTable = spark.read().table("nessie.sales.fashion_sales");
        System.out.println("Data from Iceberg:");
        icebergTable.show(10, false);

        spark.stop();
    }
}