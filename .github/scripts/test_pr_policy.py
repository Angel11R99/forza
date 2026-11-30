import unittest

from pr_policy import find_issue_references


class IssueReferenceTests(unittest.TestCase):
    def test_complete_pr_can_close_one_issue(self):
        self.assertEqual(find_issue_references("Closes #137"), [("Closes", "137")])

    def test_partial_pr_can_reference_one_issue_without_closing(self):
        self.assertEqual(find_issue_references("Refs #137"), [("Refs", "137")])

    def test_multiple_issue_directives_are_not_silently_collapsed(self):
        self.assertEqual(
            find_issue_references("Refs #137\nCloses #137"),
            [("Refs", "137"), ("Closes", "137")],
        )


if __name__ == "__main__":
    unittest.main()
