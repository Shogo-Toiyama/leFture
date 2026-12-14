import type { Element, Root } from 'hast';
import { createLowlight } from 'lowlight';
import type { Plugin } from 'unified';

import bash from 'highlight.js/lib/languages/bash';
import c from 'highlight.js/lib/languages/c';
import cpp from 'highlight.js/lib/languages/cpp';
import csharp from 'highlight.js/lib/languages/csharp';
import css from 'highlight.js/lib/languages/css';
import dart from 'highlight.js/lib/languages/dart';
import go from 'highlight.js/lib/languages/go';
import java from 'highlight.js/lib/languages/java';
import javascript from 'highlight.js/lib/languages/javascript';
import json from 'highlight.js/lib/languages/json';
import kotlin from 'highlight.js/lib/languages/kotlin';
import php from 'highlight.js/lib/languages/php';
import python from 'highlight.js/lib/languages/python';
import ruby from 'highlight.js/lib/languages/ruby';
import rust from 'highlight.js/lib/languages/rust';
import sql from 'highlight.js/lib/languages/sql';
import swift from 'highlight.js/lib/languages/swift';
import typescript from 'highlight.js/lib/languages/typescript';
import xml from 'highlight.js/lib/languages/xml';
import yaml from 'highlight.js/lib/languages/yaml';

const highlighter = createLowlight({
  bash, c, cpp, csharp, css, dart, go, java, javascript, json, kotlin, php, python, ruby, rust, sql, swift, typescript, xml, yaml,
});
highlighter.registerAlias({ python: ['python3'], cpp: ['c++'] });

const LANGUAGE_NAMES: Record<string, string> = {
  py: 'Python', python: 'Python', python3: 'Python',
  java: 'Java', js: 'JavaScript', javascript: 'JavaScript',
  ts: 'TypeScript', typescript: 'TypeScript', cpp: 'C++', 'c++': 'C++',
  c: 'C', cs: 'C#', csharp: 'C#', html: 'HTML', xml: 'XML', css: 'CSS',
  sql: 'SQL', json: 'JSON', yaml: 'YAML', yml: 'YAML', php: 'PHP',
  kotlin: 'Kotlin', kt: 'Kotlin', swift: 'Swift', rust: 'Rust',
  ruby: 'Ruby', rb: 'Ruby', bash: 'Bash', sh: 'Shell', shell: 'Shell',
};

export function codeLanguageName(language: string): string {
  const id = language.trim().toLowerCase();
  if (['text', 'plaintext', 'txt', 'plain'].includes(id)) return 'text';
  return Object.prototype.hasOwnProperty.call(LANGUAGE_NAMES, id) ? LANGUAGE_NAMES[id] : language;
}

export function highlightCode(source: string, language: string): Element['children'] {
  const id = language.trim().toLowerCase();
  if (!id || !highlighter.registered(id)) return [{ type: 'text', value: source }];
  return highlighter.highlight(id, source).children as Element['children'];
}

interface CodeBlockData {
  source: string;
  language: string;
  closed: boolean;
}

declare module 'hast' {
  interface ElementData {
    codeBlock?: CodeBlockData;
  }
}

export function getCodeBlockData(node?: Element): CodeBlockData | undefined {
  return node?.data?.codeBlock;
}

// Capture the original body before adding token spans and annotation marks.
export const rehypeCodeBlocks: Plugin<[], Root> = () => (tree, file) => {
  const markdown = String(file);
  function walk(node: Root | Element, insideList = false) {
    for (const child of node.children) {
      if (child.type !== 'element') continue;
      const code = child.children[0];
      const position = child.position;
      if (child.tagName !== 'pre' || code?.type !== 'element' || code.tagName !== 'code' || !position) {
        walk(child, insideList || child.tagName === 'li');
        continue;
      }
      const { start, end } = position;
      if (start.offset === undefined || end.offset === undefined) continue;
      const fence = /^(`{3,}|~{3,})/.exec(markdown.slice(start.offset));
      const codeText = code.children[0];
      if (!fence || (codeText && codeText.type !== 'text')) continue;

      const marks = fence[1];
      const prefix = markdown.slice(start.offset - start.column + 1, start.offset);
      const quoteDepth = prefix.split('>').length - 1;
      const lines = markdown.slice(start.offset, end.offset).split(/\r\n|\n|\r/);
      const lastSourceLine = lines[lines.length - 1];
      let lastLine = lastSourceLine;
      for (let depth = 0; depth < quoteDepth; depth++) lastLine = lastLine.replace(/^\s*> ?/, '');
      const closer = new RegExp(`^ {0,3}${marks[0]}{${marks.length},}[\\t ]*$`);
      // Indentation inside a list includes the parent list item's indentation.
      if (insideList) lastLine = lastLine.trimStart();
      const closed = lines.length > 1 && closer.test(lastLine);
      const displayed = codeText?.value ?? '';
      const body = displayed.endsWith('\n') ? displayed.slice(0, -1) : displayed;
      const bodyLineCount = lines.length - (closed ? 2 : 1);
      const endOfBody = closed ? markdown.slice(start.offset, end.offset - lastSourceLine.length) : markdown.slice(start.offset, end.offset);
      const lineEnding = /(?:\r\n|\r|\n)$/.exec(endOfBody)?.[0];
      const source = bodyLineCount > 0 && lineEnding ? body + lineEnding : body;
      const classes = code.properties.className;
      const language = Array.isArray(classes)
        ? classes.find((value): value is string => typeof value === 'string' && value.startsWith('language-'))?.slice(9) ?? ''
        : '';
      child.data = { ...child.data, codeBlock: { source, language, closed } };
      code.children = highlightCode(displayed, language);
    }
  }
  walk(tree);
};
