"""Check that each possible secret is reachable by a single decision strategy."""
from pathlib import Path
import re
import unittest


def solvable(words, attempts):
    if not attempts:
        return False
    for guess in words:
        groups = {}
        for word in words:
            if word != guess:
                score = sum(a == b for a, b in zip(word, guess))
                groups.setdefault(score, []).append(word)
        if all(solvable(group, attempts - 1) for group in groups.values()):
            return True
    return False


def verify_puzzles():
    self = unittest.TestCase()
    source = Path("lua/puzzles.lua").read_text()
    groups = re.findall(r'"([A-Z]+ [A-Z ]+)"', source)
    self.assertEqual(len(groups), 9)
    for i, group in enumerate(groups):
        words = group.split()
        level = i // 3
        self.assertEqual(len(words), 6 + 2 * level)
        self.assertEqual(len(set(words)), len(words))
        self.assertEqual({len(w) for w in words}, {5 + level})
        self.assertTrue(solvable(words, (5, 4, 4)[level]), group)


class TerminalTest(unittest.TestCase):
    def test_puzzles(self):
        verify_puzzles()
