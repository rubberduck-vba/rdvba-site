// Runs before the page is drawn, so that nothing flashes. The keys are the ones the site has always used.
(() => {
    const read = key => { try { return localStorage.getItem(key); } catch { return null; } };
    const write = (key, value) => { try { localStorage.setItem(key, value); } catch { /* storage is refused: nothing is kept */ } };
    const showTheme = () => { document.documentElement.dataset.bsTheme = read('theme') === 'dark' ? 'dark' : 'light'; };

    // The root is French. Someone who chose English goes to the English home page, unless a link of the site led here.
    if (location.pathname === '/' && read('display-language') === 'en' && !document.referrer.startsWith(`${location.origin}/`)) {
        location.replace(`/home${location.search}${location.hash}`);
    }

    showTheme();
    // The back button can restore a page as it was before the theme changed.
    addEventListener('pageshow', event => { if (event.persisted) showTheme(); });

    addEventListener('click', event => {
        const link = event.target instanceof Element && event.target.closest('a[data-language]');
        if (link) write('display-language', link.dataset.language);
    });
})();
