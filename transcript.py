"""Run statements in a python shell and save the transcript to a file."""
import io
import sys
from contextlib import redirect_stdout

out_file, statements = sys.argv[1], sys.argv[2:]
buf = io.StringIO()
namespace = {}
with redirect_stdout(buf):
    print("$ python3.11")
    for stmt in statements:
        print(">>> " + stmt)
        exec(compile(stmt, "<stdin>", "single"), namespace)
    print(">>> exit()")
text = buf.getvalue()
print(text)
with open(out_file, "w", encoding="utf-8") as f:
    f.write(text)
