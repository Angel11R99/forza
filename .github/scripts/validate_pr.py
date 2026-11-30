import json
import os
import re
import subprocess
import sys

from pr_policy import find_issue_references


def gh(path):
    result = subprocess.run(["gh", "api", path], check=True, text=True, capture_output=True)
    return json.loads(result.stdout)


def gh_paginated(path):
    result = subprocess.run(["gh", "api", "--paginate", "--slurp", path], check=True, text=True, capture_output=True)
    return [item for page in json.loads(result.stdout) for item in page]


repo = os.environ["GH_REPO"]
pr_number = int(os.environ["PR_NUMBER"])
branch = os.environ["HEAD_REF"]
body = os.environ.get("PR_BODY") or ""
pr = gh(f"repos/{repo}/pulls/{pr_number}")
references = find_issue_references(body)
if len(references) != 1:
    sys.exit("PR must reference exactly one issue with 'Closes #N' or 'Refs #N'.")
reference_type, issue_number_text = references[0]
issue_number = int(issue_number_text)
issue = gh(f"repos/{repo}/issues/{issue_number}")
if "pull_request" in issue:
    sys.exit("The referenced item is a pull request, not an issue.")
open_prs = gh_paginated(f"repos/{repo}/pulls?state=open&per_page=100")
labels = {item["name"] for item in issue["labels"]}
same_pr_is_in_review = "status:in-review" in labels and any(
    other["number"] == pr_number
    and any(
        int(number) == issue_number
        for _, number in find_issue_references(other.get("body") or "")
    )
    for other in open_prs
)
if "status:approved" not in labels and not same_pr_is_in_review:
    sys.exit(f"Issue #{issue_number} is not approved (missing status:approved).")
if {"status:rejected", "status:duplicate"} & labels:
    sys.exit("Rejected or duplicate issues cannot be used for a contribution.")
if not re.fullmatch(rf"issue/{issue_number}-[a-z0-9]+(?:-[a-z0-9]+)*", branch):
    sys.exit(f"Branch must match issue/{issue_number}-short-description (lowercase ASCII).")
if pr["base"]["ref"] != "main":
    sys.exit("Contribution PRs must target main.")
for other in open_prs:
    if other["number"] == pr_number:
        continue
    other_body = other.get("body") or ""
    if any(
        int(number) == issue_number
        for _, number in find_issue_references(other_body)
    ):
        sys.exit(f"Another open PR #{other['number']} already targets issue #{issue_number}.")
completion = "complete" if reference_type.lower() != "refs" else "partial"
print(
    f"PR #{pr_number} satisfies the contribution policy for {completion} work "
    f"on issue #{issue_number}."
)
