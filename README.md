# Static HTML "Hello World" Website on GCP (Infrastructure Manager)

This project provisions a **Google Cloud Storage (GCS)** static website bucket using **Google Cloud Infrastructure Manager (Infra Manager)** and deploys a basic "Hello, World!" HTML site to it.

## Project Structure

```text
.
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

1. A Google Cloud project with billing enabled.
2. [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) installed and authenticated:
   ```bash
   gcloud auth login
   ```
3. Permissions in your GCP project to enable APIs, create a service account, grant IAM roles, run Infra Manager deployments, and upload files to Cloud Storage.

---

## Step-by-Step Deployment

### 1. Set Environment Variables

Set your project ID, deployment location (must be a [supported Infra Manager region](https://cloud.google.com/infrastructure-manager/docs/locations), such as `us-central1` or `europe-west1`), deployment name, and service account name:

```bash
export PROJECT_ID="your-gcp-project-id"
export INFRA_LOCATION="us-central1"
export DEPLOYMENT_ID="hello-world-site"
export SA_NAME="infra-manager-deployer"
export SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

gcloud config set project "${PROJECT_ID}"
```

### 2. Enable Required APIs

Enable the Infrastructure Manager and Cloud Storage APIs:

```bash
gcloud services enable \
  config.googleapis.com \
  storage.googleapis.com
```

### 3. Create a Service Account for Infra Manager

Infra Manager requires a user-managed service account to actuate Terraform resources.

```bash
gcloud iam service-accounts create "${SA_NAME}" \
  --display-name="Infra Manager Static Website Deployer"
```

Grant the service account the roles required to run Infra Manager and manage Cloud Storage buckets:

```bash
# Required for Infra Manager to execute deployments
gcloud projects add-iam-policy-binding "${PROJECT_ID}" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/config.agent"

# Required to create the GCS bucket and configure IAM policies
gcloud projects add-iam-policy-binding "${PROJECT_ID}" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/storage.admin"
```

> If you are not a Project Owner, you may also need `roles/iam.serviceAccountUser` on `${SA_EMAIL}` to attach it to the deployment.

### 4. Provision Infrastructure with Infrastructure Manager

Run the following command from the root of this repository:

```bash
gcloud infra-manager deployments apply \
  "projects/${PROJECT_ID}/locations/${INFRA_LOCATION}/deployments/${DEPLOYMENT_ID}" \
  --service-account="projects/${PROJECT_ID}/serviceAccounts/${SA_EMAIL}" \
  --local-source="infra" \
  --input-values="project_id=${PROJECT_ID}"
```

#### Optional Input Variables

You can customize the bucket region or specify a custom globally unique bucket name via `--input-values`:

```bash
gcloud infra-manager deployments apply \
  "projects/${PROJECT_ID}/locations/${INFRA_LOCATION}/deployments/${DEPLOYMENT_ID}" \
  --service-account="projects/${PROJECT_ID}/serviceAccounts/${SA_EMAIL}" \
  --local-source="infra" \
  --input-values="project_id=${PROJECT_ID},region=EU,bucket_name=my-unique-hello-world-bucket"
```

| Variable | Description | Default |
| --- | --- | --- |
| `project_id` | GCP project ID (required) | — |
| `region` | Cloud Storage bucket location (`US`, `EU`, `us-central1`, etc.) | `US` |
| `bucket_name` | Globally unique GCS bucket name | `<project_id>-hello-world-site` |

### 5. Upload the Static Website Files

Retrieve the bucket name from the latest deployment revision and upload the HTML files from `site/`:

```bash
LATEST_REVISION=$(gcloud infra-manager deployments describe \
  "projects/${PROJECT_ID}/locations/${INFRA_LOCATION}/deployments/${DEPLOYMENT_ID}" \
  --format="value(latestRevision)")

BUCKET_NAME=$(gcloud infra-manager revisions describe "${LATEST_REVISION}" \
  --format="value(applyResults.outputs.bucket_name.value)")

gcloud storage cp --cache-control="public, max-age=300" site/* "gs://${BUCKET_NAME}/"
```

### 6. View Your Website URL

Get the public URL from the deployment outputs:

```bash
gcloud infra-manager revisions describe "${LATEST_REVISION}" \
  --format="value(applyResults.outputs.website_url.value)"
```

Open the returned URL (`https://storage.googleapis.com/<bucket-name>/index.html`) in your browser to see the **Hello, World!** page.

---

## Updating the Website

1. Edit files in `site/` (`index.html`, `404.html`, etc.).
2. Sync your changes to the bucket:
   ```bash
   gcloud storage rsync --recursive --delete-unmatched-destination-objects site "gs://${BUCKET_NAME}"
   ```

---

## Cleanup / Teardown

To delete the Cloud Storage bucket (including uploaded files) and the Infra Manager deployment:

```bash
gcloud infra-manager deployments delete \
  "projects/${PROJECT_ID}/locations/${INFRA_LOCATION}/deployments/${DEPLOYMENT_ID}"
```

Optionally, remove the deployer service account if you no longer need it:

```bash
gcloud iam service-accounts delete "${SA_EMAIL}"
```

---

## Troubleshooting

- **Bucket name already taken:** GCS bucket names are globally unique across all of Google Cloud. Pass a custom `bucket_name` in `--input-values`.
- **Public access blocked by Organization Policy:** If your GCP organization enforces `constraints/storage.publicAccessPrevention`, granting `allUsers` access will fail. In that case, serve the bucket behind a Cloud Load Balancer with a backend bucket and signed URLs or organization-approved ingress instead.
- **Custom domain with HTTPS:** GCS serves direct URLs over HTTPS at `https://storage.googleapis.com/<bucket>/index.html`. If you want to serve from your own domain (e.g., `https://example.com`), add an External Application Load Balancer + Cloud CDN pointing to this bucket as a backend bucket.
