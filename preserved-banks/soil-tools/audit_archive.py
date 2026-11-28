"""Read-only audit of user-provided soil resource bundle."""
import sys, zipfile, tempfile, pathlib, subprocess, shutil, re
def brief(s,n=5500): return s[:n]
with zipfile.ZipFile(sys.argv[1]) as z:
    print("OUTER_ARCHIVE",len(z.infolist()))
    for f in z.infolist():
        print("OUTER_ENTRY",repr(f.filename),f.file_size)
    bad=z.testzip()
    if bad: raise ValueError("Bad outer entry "+bad)
    for f in z.infolist():
        if f.is_dir(): continue
        if f.filename.lower().endswith(".zip"):
            if f.file_size>500_000_000: raise ValueError("Nested file too large")
            with tempfile.TemporaryFile() as b:
                with z.open(f) as src: shutil.copyfileobj(src,b)
                b.seek(0)
                with zipfile.ZipFile(b) as inner:
                    print("INNER_ARCHIVE",f.filename,len(inner.infolist()))
                    files=[x for x in inner.infolist() if not x.is_dir()]
                    for x in files[:150]: print("INNER_ENTRY",repr(x.filename),x.file_size)
                    for x in files:
                        basename=pathlib.PurePosixPath(x.filename).name.lower()
                        if basename in {"readme.md","readme.rmd","license","license.md","description","pyproject.toml","requirements.txt"} and x.file_size<500000:
                            print("DOC_BEGIN",x.filename)
                            print(brief(inner.read(x).decode("utf-8",errors="replace")))
                            print("DOC_END")
                    for x in files:
                        if x.filename.lower().endswith((".r",".py")) and x.file_size<200000:
                            s=inner.read(x).decode("utf-8",errors="replace")
                            lines=[l.strip() for l in s.splitlines() if re.search(r"(^\s*def |<-\s*function\s*\(|QUEFTS|randomForest|soil.*nutrient|fertilizer.*recommend)",l,re.I)]
                            if lines: print("CODE_INDEX",x.filename,brief(" | ".join(lines),1200))
                    print("INNER_CRC",inner.testzip())
        elif f.filename.lower().endswith(".pdf"):
            if not shutil.which("pdftotext"): print("PDF_TOOL_MISSING",f.filename); continue
            with tempfile.TemporaryDirectory() as t:
                p=pathlib.Path(t)/"doc.pdf"
                with z.open(f) as src,p.open("wb") as dest: shutil.copyfileobj(src,dest)
                r=subprocess.run(["pdftotext","-layout","-f","1","-l","8",str(p),"-"],capture_output=True,timeout=60)
                print("PDF_BEGIN",f.filename,"exit",r.returncode)
                print(brief(r.stdout.decode("utf-8",errors="replace"),11500))
                print("PDF_END")
