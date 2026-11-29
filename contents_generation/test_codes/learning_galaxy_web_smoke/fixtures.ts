export const streams: { signal: AbortSignal; emit: (event: object) => void; close: () => void }[] = [];
export const messages = new Map<string, object[]>();
export const requests: { name: string; respond: (value: number | string | null) => void }[] = [];
export const supabase = {
  rpc: (name: string) => {
    if (name !== 'get_my_galaxy_star_counts' && name !== 'get_my_galaxy_activity_stats') throw new Error(name);
    return new Promise((resolve) => requests.push({
      name,
      respond: (value) => resolve(
        value === null
          ? { data: null, error: { message: 'failed' } }
          : name === 'get_my_galaxy_star_counts'
            ? { data: [{ total_stars: value, star_rows: 1, by_source: {} }], error: null }
            : { data: [{ lecture_count: 1, lecture_seconds: 3600, chat_message_count: 2 }], error: null },
      ),
    }));
  },
};

export class ChatSendError extends Error {}
export const getChatMessage = async () => null;
export const listChatAttachments = async () => [];
export const listChatMessages = async (threadId: string) => ({ messages: messages.get(threadId) ?? [], hasMore: false });
export const newClientMessageId = () => String(streams.length + 1);
export const removeChatAttachment = async () => {};
export const stopChatMessage = async () => {};
export const setChatAttachmentSelected = async () => {};
export const sendChatMessage = async (_: unknown, emit: (event: object) => void, signal: AbortSignal) =>
  new Promise<void>((close, reject) => {
    signal.addEventListener('abort', () => reject(new DOMException('Aborted', 'AbortError')), { once: true });
    streams.push({ signal, emit, close });
  });
