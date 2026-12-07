import { createRoot } from 'react-dom/client';
import { MemoryRouter } from 'react-router-dom';
import { LanguageProvider } from '../../../webapp/src/i18n/LanguageContext';
import { AnnotatedMarkdown } from '../../../webapp/src/components/annotations/AnnotatedMarkdown';
import { ReviewCodeBlock } from '../../../webapp/src/components/CodeBlock';
import { ReviewCardBlockView } from '../../../webapp/src/components/ReviewCardBlockView';
import { ChatMessageItem } from '../../../webapp/src/components/chat/ChatMessageItem';
import type { LocalChatMessage } from '../../../webapp/src/hooks/useChatConversation';
import '../../../webapp/src/index.css';

const python = '# Project onto a unit vector to get the signed distance.\n# Keep the sign to distinguish direction.\ndef project(vector, direction):\n    return sum(a * b for a, b in zip(vector, direction))\n\nlabel = "projection"\n';
const java = '// Missing labels count as zero.\nstatic int count(List<String> labels) {\n    return labels == null ? 0 : labels.size();\n}\n';
const plain = '\tstep 1: compare [2] with ⟦3⟧ and $x  \n\n\tstep 2: keep <tag> & whitespace exactly\n';
const fence = (lang: string, source: string) => `~~~~${lang}\n${source}~~~~`;
const note = fence('python', python) + '\n\nParagraph after code.';
const assistant: LocalChatMessage = {
  id: 'preview-assistant', thread_id: 'preview',
  role: 'assistant', status: 'streaming', context: {},
  content: fence('', plain) + '\n\n~~~python\nprint("streaming")',
  citations: [], credits_charged_micro: null, created_at: '2026-12-06T00:00:00Z',
};

createRoot(document.getElementById('root')!).render(
  <MemoryRouter>
    <LanguageProvider>
      {new URLSearchParams(location.search).has('comparison') ? (
        <main id="preview">
          {[false, true].map(dark => (
            <section key={String(dark)} className={dark ? 'chat-markdown' : undefined}>
              <ReviewCodeBlock language="python" source={python} />
              <ReviewCodeBlock language="java" source={java} />
              <ReviewCodeBlock language="" source={plain.replace('⟦3⟧', '[[3]]')} />
            </section>
          ))}
        </main>
      ) : <main id="preview">
        <section>
          <div id="notes">
            <AnnotatedMarkdown
              className="dnv-prose"
              markdown={note}
              rawMarkdown={note}
              annotations={[{
                id: 'preview-annotation',
                annotation_type: 'notes',
                annotated_words: 'Paragraph',
                start_idx: python.length + 1,
                end_idx: python.length + 1 + 'Paragraph'.length,
                contents: 'Preview',
              }]}
              blockIdx={null}
            />
          </div>
          <div id="cards" className="rcv-blocks">
            <ReviewCardBlockView block={{ type: 'code', language: 'java', code_string: java }}
              annotations={[]} blockIdx={0} />
            <ReviewCardBlockView block={{ type: 'code', language: 'latex', code_string: 'x^2' }}
              annotations={[]} blockIdx={1} />
          </div>
        </section>
        <section id="chat" className="chat-page">
          <ChatMessageItem message={assistant} onOpenCitation={() => {}} />
        </section>
      </main>}
    </LanguageProvider>
  </MemoryRouter>,
);
