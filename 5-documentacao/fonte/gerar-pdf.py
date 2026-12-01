#!/usr/bin/env python3
"""Gera o PDF da documentação a partir de documentacao-slowdown.html.

Uso (na pasta 5-documentacao/fonte):
    python gerar-pdf.py                      # cria ../documentacao-slowdown-v2.1.pdf
    python gerar-pdf.py saida.pdf            # escolhe o nome do arquivo

Precisa do Google Chrome ou do Microsoft Edge instalado (usa o modo headless).
As imagens são lidas de ../diagramas e de ../../4-MVP/prints.
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

AQUI = Path(__file__).resolve().parent
HTML = AQUI / "documentacao-slowdown.html"
SAIDA = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else (AQUI.parent / "documentacao-slowdown-v2.1.pdf")

CANDIDATOS = [
    os.environ.get("CHROME_PATH", ""),
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    "/usr/bin/google-chrome",
    "/usr/bin/chromium",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
]


def achar_navegador():
    for c in CANDIDATOS:
        if c and Path(c).exists():
            return c
    for nome in ("google-chrome", "chromium", "chrome", "msedge"):
        achado = shutil.which(nome)
        if achado:
            return achado
    sys.exit("Chrome/Edge não encontrado. Defina CHROME_PATH com o caminho do executável.")


def main():
    nav = achar_navegador()
    with tempfile.TemporaryDirectory() as perfil:
        cmd = [
            nav, "--headless=new", "--disable-gpu", "--no-sandbox",
            f"--user-data-dir={perfil}", "--allow-file-access-from-files",
            "--no-pdf-header-footer", f"--print-to-pdf={SAIDA}", HTML.as_uri(),
        ]
        subprocess.run(cmd, check=True, timeout=300)
    print(f"PDF gerado: {SAIDA} ({SAIDA.stat().st_size / 1_000_000:.1f} MB)")


if __name__ == "__main__":
    main()
