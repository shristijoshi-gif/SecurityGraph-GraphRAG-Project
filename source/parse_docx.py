#!/usr/bin/env python3
"""Parse .docx file without python-docx library by extracting XML directly."""

import zipfile
import sys
import re
from xml.etree import ElementTree as ET

def extract_text_from_docx(docx_path):
    """Extract all text from a .docx file."""
    try:
        # Open the .docx file as a zip archive
        with zipfile.ZipFile(docx_path, 'r') as zip_ref:
            # Read the main document XML
            xml_content = zip_ref.read('word/document.xml')

        # Parse XML
        tree = ET.fromstring(xml_content)

        # Define namespace
        namespaces = {
            'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
        }

        # Extract all text elements
        paragraphs = []
        for paragraph in tree.findall('.//w:p', namespaces):
            texts = []
            for text_element in paragraph.findall('.//w:t', namespaces):
                if text_element.text:
                    texts.append(text_element.text)
            if texts:
                paragraphs.append(''.join(texts))

        return '\n'.join(paragraphs)

    except Exception as e:
        return f"Error: {str(e)}"

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python parse_docx.py <docx_file>")
        sys.exit(1)

    docx_file = sys.argv[1]
    text = extract_text_from_docx(docx_file)
    print(text)
