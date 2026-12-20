from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from checklist import render


class Checklist(unittest.TestCase):
    def test_sample(self):
        page = render(Path(__file__).with_name("example.csv"))
        self.assertIn('["Daily", "Loose", "Notes"]', page)
        self.assertNotIn("__ROWS__", page)

    def test_bad_plans(self):
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / "plan.csv"
            for body in ("", "a,b", "a,,c", "a,b,X\nd,e,x", "a,b,c,d"):
                path.write_text("page,folder,app\n" + body)
                with self.assertRaises(ValueError):
                    render(path)

    def test_html_and_commas(self):
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / "plan.csv"
            path.write_text('page,folder,app\nA,"Maps, etc",</script>')
            page = render(path)
            self.assertIn("Maps, etc", page)
            self.assertEqual(page.count("</script>"), 1)
