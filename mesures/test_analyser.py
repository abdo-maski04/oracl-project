import unittest
from analyser import BASE, extract


class Reference(unittest.TestCase):
    def test_source(self):
        data = BASE.read_bytes()
        ref = extract(data)
        self.assertEqual(sum(map(len, ref.values())), 25)
        self.assertEqual([v["1"][1] for v in ref.values()], [20, 4, 30, 360, 10])

    def test_rejets(self):
        data = BASE.read_bytes()
        row = data.splitlines()[1]
        for invalid in [data.replace(row, b""), data+b"\n"+row,
                        data.replace(b"20689,94", b"0", 1), data+b"ORA-00942",
                        data.replace(b"20689,94", b"0")]:
            with self.assertRaises(ValueError):
                extract(invalid, reference=extract(data))


if __name__ == "__main__":
    unittest.main()
