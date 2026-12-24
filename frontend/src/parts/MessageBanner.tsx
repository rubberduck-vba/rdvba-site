import { useState } from 'react';
import { type SiteMessage, useApi } from '../api.ts';
import { useText } from '../language.ts';
import { readStored, store } from '../storage.ts';

const texts = { close: { fr: 'Fermer ce message', en: 'Close this message' } };

const colours: Readonly<Record<SiteMessage['kind'], string>> = {
    info: 'alert-info', success: 'alert-success', warning: 'alert-warning', danger: 'alert-danger',
};

const closedMessage = 'closed-message';

/** The site's message, when there is one. Once closed, it stays closed in this browser until another message replaces it. */
export function MessageBanner() {
    const text = useText();
    const { value: message } = useApi<SiteMessage>('admin/sitemessage');
    const [closed, setClosed] = useState<string>();

    const close = (key: string) => {
        store(closedMessage, key);
        setClosed(key);
    };

    // An answer without a kind isn't a message to show.
    const shown = message && message.kind in colours && message.key !== (closed ?? readStored(closedMessage));
    return (
        <div role="status">
            {shown && (
                <div className={`alert ${colours[message.kind]} alert-dismissible rounded-0 text-center mb-0`}>
                    {text({ fr: message.messageFR, en: message.messageEN })}
                    <button type="button" className="btn-close" aria-label={text(texts.close)} onClick={() => close(message.key)} />
                </div>
            )}
        </div>
    );
}
