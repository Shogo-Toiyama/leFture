import { createContext, useContext, useEffect, useRef, useState, type ComponentPropsWithoutRef, type ReactNode } from 'react';
import type { ElementContent } from 'hast';
import { Check, Copy } from 'lucide-react';
import type { ExtraProps } from 'react-markdown';
import { useLanguage } from '../i18n/LanguageContext';
import { codeLanguageName, getCodeBlockData, highlightCode } from '../lib/codeHighlight';
import { writeClipboard } from '../lib/clipboard';
import './code-block.css';

export const CodeBlockStreamingContext = createContext(false);

interface CodeBlockProps {
  source: string;
  language: string;
  copyEnabled?: boolean;
  children: ReactNode;
}

function CodeBlock({ source, language, copyEnabled = true, children }: CodeBlockProps) {
  const { t } = useLanguage();
  const [copied, setCopied] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);
  const label = t(copied ? 'codeBlockCopied' : 'codeBlockCopy');

  async function copy() {
    if (!(await writeClipboard(source))) return;
    setCopied(true);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setCopied(false), 1600);
  }

  return (
    <div className="code-block">
      <div className="code-block__header">
        <span className="code-block__language" data-language={codeLanguageName(language)} />
        {copyEnabled && (
          <button
            type="button"
            className="code-block__copy"
            aria-label={label}
            title={label}
            data-copied={copied}
            onClick={() => void copy()}
          >
            {copied ? <Check size={14} aria-hidden="true" /> : <Copy size={14} aria-hidden="true" />}
          </button>
        )}
      </div>
      <pre className="code-block__body">{children}</pre>
    </div>
  );
}

export function MarkdownCodeBlock({ node, children, ...props }: ComponentPropsWithoutRef<'pre'> & ExtraProps) {
  const streaming = useContext(CodeBlockStreamingContext);
  const data = getCodeBlockData(node);
  if (!data) return <pre {...props}>{children}</pre>;
  return <CodeBlock source={data.source} language={data.language} copyEnabled={!streaming || data.closed}>{children}</CodeBlock>;
}

function renderToken(node: ElementContent, index: number): ReactNode {
  if (node.type === 'text') return node.value;
  if (node.type !== 'element') return null;
  const classes = node.properties.className;
  return <span key={index} className={Array.isArray(classes) ? classes.join(' ') : undefined}>{node.children.map(renderToken)}</span>;
}

export function ReviewCodeBlock({ source, language }: { source: string; language: string }) {
  return <CodeBlock source={source} language={language}><code>{highlightCode(source, language).map(renderToken)}</code></CodeBlock>;
}
