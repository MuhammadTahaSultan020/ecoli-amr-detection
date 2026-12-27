import subprocess, sys, gzip
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from assembly_stats import stats

def write(tmp_path, text, name="a.fasta"):
    p = tmp_path / name; p.write_text(text); return p

def test_known_assembly(tmp_path):
    # lengths 100, 80, 20 -> total 200, half=100 reached by first contig
    p = write(tmp_path, ">c1\n" + "A"*100 + "\n>c2\n" + "G"*80 + "\n>c3\n" + "C"*20 + "\n")
    s = stats(p)
    assert s["contigs"] == 3 and s["total_length_bp"] == 200
    assert s["largest_contig_bp"] == 100 and s["n50_bp"] == 100 and s["l50"] == 1
    assert s["gc_percent"] == 50.0

def test_n50_mid(tmp_path):
    # lengths 60,50,40,30 total 180 half 90 -> 60+50 crosses, N50=50 L50=2
    p = write(tmp_path, "".join(f">c{i}\n{'A'*n}\n" for i, n in enumerate([60,50,40,30])))
    s = stats(p); assert (s["n50_bp"], s["l50"]) == (50, 2)

def test_gzip_and_multiline(tmp_path):
    p = tmp_path / "a.fasta.gz"
    with gzip.open(p, "wt") as fh: fh.write(">c1\nACGT\nACGT\n>c2\nTTTT\n")
    s = stats(p); assert s["contigs"] == 2 and s["total_length_bp"] == 12

def test_cli(tmp_path):
    p = write(tmp_path, ">c1\nACGTACGT\n")
    out = subprocess.run([sys.executable, str(ROOT/"scripts/assembly_stats.py"), str(p)],
                         capture_output=True, text=True, check=True).stdout
    assert "contigs\t1" in out and "total_length_bp\t8" in out
