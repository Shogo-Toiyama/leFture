export const streams: { signal: AbortSignal; emit: (event: object) => void; close: () => void }[] = [];
export const messages = new Map<string, object[]>();
export const requests: {
  signal: AbortSignal;
  respond: (count: number | string | null) => void;
}[] = [];
export const supabase = {
  rpc: (name: string) => {
    if (name !== 'get_my_galaxy_star_counts') throw new Error(name);
    return {
      abortSignal: (signal: AbortSignal) =>
        new Promise((resolve) => requests.push({
          signal, respond: (count) => resolve({ data: count === null ? null : [{ total_stars: count }], error: null }),
        })),
    };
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
