import re


ISSUE_REFERENCE_PATTERN = re.compile(
    r"(?im)^\s*(close[sd]?|fix(?:es|ed)?|resolve[sd]?|refs?)\s+#(\d+)\b"
)


def find_issue_references(body):
    """Return each explicit closing or non-closing issue reference."""
    return ISSUE_REFERENCE_PATTERN.findall(body or "")
