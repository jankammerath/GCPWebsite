# Static HTML "Hello World" Website on GCP (Infrastructure Manager)

This project provisions a **Google Cloud Storage (GCS)** static website bucket using **Google Cloud Infrastructure Manager (Infra Manager)** and deploys a basic "Hello, World!" HTML site to it.

## Project Structure

```text
.
├── gcpconfig.toml       # Deployment configuration (similar to samconfig.toml)
├── Makefile             # Simple commands: bootstrap, deploy, sync, url, destroy
├── infra/
│   ├── main.tf          # GCS bucket and public read IAM policy
│   ├── variables.tf     # Input variables (project_id, region, bucket_name)
│   ├── outputs.tf       # Outputs including bucket name and public website URL
│   └── versions.tf      # Terraform and Google provider version constraints
├── site/
│   ├── index.html       # Main "Hello, World!" page
│   └── 404.html         # Custom 404 error page
├── .gitignore
└── README.md
```

> **Note:** `infra/versions.tf` intentionally omits a `backend` block because Infra Manager manages Terraform state automatically.

---

## Prerequisites

1. A Google Cloud project with billing enabled (`api-project-178406302445`).
2. [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) installed and authenticated:
   ```bash
   gcloud auth login
   ```
3. Python 3.11+ and `make` (both available on macOS).

---

## Configuration

All deployment parameters live in `gcpconfig.toml`:

```toml
version = 1

[default.deploy.parameters]
project_id = "api-project-178406302445"
location = "europe-west3"
deployment_id = "hello-world-site"
service_account = "infra-manager-deployer"
bucket_region = "europe-west3"
bucket_name = "api-project-178406302445-hello-world-site"
```

| Key | Description |
| --- | --- |
| `project_id` | GCP project ID |
| `location` | [Supported Infra Manager region](https://cloud.google.com/infrastructure-manager/docs/locations) (e.g., `us-central1`, `europe-west1`) |
| `deployment_id` | Name of the Infra Manager deployment |
| `service_account` | Service account name used by Infra Manager |
| `bucket_region` | Cloud Storage bucket location (`US`, `EU`, `us-central1`, etc.) |
| `bucket_name` | Optional globally unique bucket name (defaults to `<project_id>-hello-world-site` when empty) |

You can add additional environments (e.g. `[prod.deploy.parameters]`) and target them with `ENV=prod` (e.g. `make deploy ENV=prod`).

---

## Usage

### 1. One-time Setup (APIs & Service Account)

```bash
make bootstrap
```

### 2. Deploy Infrastructure & Website

```bash
make deploy
```

This runs Infra Manager against `infra/`, syncs `site/` to the bucket, and prints the live website URL.

### 3. Update HTML Files Only

After editing files in `site/`, sync without re-running Infra Manager:

```bash
make sync
```

### 4. Print Website URL

```bash
make url
```

### 5. Teardown

Delete the Cloud Storage bucket (including uploaded files) and the Infra Manager deployment:

```bash
make destroy
```

---

## Troubleshooting

- **Bucket name already taken:** GCS bucket names are globally unique across all of Google Cloud. Set a custom `bucket_name` in `gcpconfig.toml`.
- **Public access blocked by Organization Policy:** If your GCP organization enforces `constraints/storage.publicAccessPrevention`, granting `allUsers` access will fail. Serve the bucket behind a Cloud Load Balancer with a backend bucket instead.
- **Custom domain with HTTPS:** GCS serves direct URLs over HTTPS at `https://storage.googleapis.com/<bucket>/index.html`. For a custom domain, place an External Application Load Balancer + Cloud CDN in front of the bucket.
