# Serverless resume

My resume as a website. The live page is static HTML on Vercel, which publishes every push to `main`.

This repository also holds a second way to run it, on Google Cloud, with a visitor counter and a deploy that needs no stored key. **That version is tested but not deployed**, and the live page does not use it.

## The Google Cloud version

```
 visitor --> Firebase Hosting (CDN) --> public/

 /api/visits --> Cloud Run function --> Firestore

 git push --> GitHub Actions: tests --> publish the site, without a stored key
```

| Part | Choice | Why |
|---|---|---|
| Hosting and CDN | Firebase Hosting | A CDN and HTTPS without paying for a load balancer |
| API | Cloud Run function, Python | Scales to zero, limited to 2 instances |
| Database | Firestore | Adds the visits itself, so none are lost when many arrive together |
| Infrastructure | Terraform | All of the above, plus the GitHub login |
| CI/CD | GitHub Actions | Signs in with Workload Identity Federation, and may only change the site |

The counter stores one number. It does not store addresses, cookies or anything else about visitors.

**Status:** the counter is tested against a Firestore emulator, including 60 visits at the same moment, and the Terraform is validated on every push. The page no longer calls the counter.

### Deploy it

You need a Google Cloud project with billing turned on. Cloud Shell already has `gcloud` and Terraform. Elsewhere, install both.

```bash
gcloud auth application-default login
cd terraform
terraform init
terraform apply -var project_id=YOUR_PROJECT_ID
```

Terraform prints three values. Add them in GitHub under Settings, Secrets and variables, Actions, Variables. The next push to `main` publishes the site at `https://YOUR_PROJECT_ID.web.app`.

After changing the function in `api/`, run `terraform apply` again.

### Test the counter locally

```bash
pip install -r api/requirements.txt pytest
npx firebase-tools emulators:exec --only firestore --project demo-test "GOOGLE_CLOUD_PROJECT=demo-test python -m pytest api"
```
