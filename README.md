# Static HTML "Hello World" Website on GCP (Firebase Hosting + Infrastructure Manager)

This project provisions a **Firebase Hosting** site (with free global CDN and free managed SSL for custom domains) using **Google Cloud Infrastructure Manager (Infra Manager)** and deploys a basic "Hello, World!" HTML site to it.

## Project Structure

```text
.
├── gcpconfig.toml       # Deployment configuration (similar to samconfig.toml)
├── firebase.json        # Firebase Hosting public directory & site config
├── Makefile             # Simple commands: bootstrap, deploy, sync, url, dns, destroy
├── infra/
│   ├── main.tf          # Firebase project, Hosting site, and optional custom domain
│   ├── variables.tf     # Input variables (project_id, site_id, custom_domain)
│   ├── outputs.tf       # Website URL, custom domain URL, and required DNS records
│   └── versions.tf      # Terraform and google-beta provider constraints
├── site/
│   ├── index.html       # Main "Hello, World!" page
│   └── 404.html         # Custom 404 error page
├── .gitignore
└── README.md
```

> **Note:** `infra/versions.tf` intentionally omits a `backend` block because Infra Manager manages Terraform state automatically.

---

## Prerequisites

1. A Google Cloud project (`api-project-178406302445`).
2. [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) installed and authenticated:
   ```bash
   gcloud auth login
   ```
3. Node.js (`npx`) for uploading static files via `firebase-tools`, plus Python 3.11+ and `make` (available on macOS).
4. Authenticate Firebase CLI once before your first `make deploy` / `make sync`:
   ```bash
   npx --yes firebase-tools login
   ```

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
site_id = "hello-world-178406302445"
custom_domain = ""
```

| Key | Description |
| --- | --- |
| `project_id` | GCP project ID |
| `location` | [Supported Infra Manager region](https://cloud.google.com/infrastructure-manager/docs/locations) (e.g., `europe-west3`, `us-central1`) |
| `deployment_id` | Name of the Infra Manager deployment |
| `service_account` | Service account name used by Infra Manager |
| `site_id` | Globally unique Firebase Hosting site ID (max 30 chars, lowercase letters/digits/hyphens; must match `"site"` in `firebase.json`) |
| `custom_domain` | Optional custom domain (e.g., `example.com` or `www.example.com`) for free managed SSL |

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

This runs Infra Manager against `infra/`, uploads `site/` to Firebase Hosting, and prints your default `https://<site_id>.web.app` URL.

### 3. Attach a Custom Domain with Free SSL (Optional)

1. Set `custom_domain` in `gcpconfig.toml` (e.g., `custom_domain = "www.example.com"`).
2. Run `make deploy`.
3. Print the required DNS records:
   ```bash
   make dns
   ```
4. Add those DNS records at your domain registrar. Firebase automatically verifies the domain and provisions/renews the free SSL certificate.

### 4. Update HTML Files Only

After editing files in `site/`, publish changes without re-running Infra Manager:

```bash
make sync
```

### 5. Print Website URL

```bash
make url
```

### 6. Teardown

Delete the Firebase Hosting site, custom domain, and Infra Manager deployment:

```bash
make destroy
```

---

## Troubleshooting

- **`site_id` already taken or too long:** Firebase Hosting site IDs are globally unique and must be 30 characters or fewer (lowercase letters, digits, hyphens). Update both `site_id` in `gcpconfig.toml` and `"site"` in `firebase.json`.
- **Firebase CLI not authenticated:** Run `npx --yes firebase-tools login` once before running `make sync` or `make deploy`.
