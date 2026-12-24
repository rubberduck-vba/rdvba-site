const openMenus = () => document.querySelectorAll<HTMLDetailsElement>('details[data-menu][open]');

/** Closes an open menu on Escape, on a click elsewhere, and when the focus leaves it. */
export function listenForMenus() {
    const closeOthers = (event: Event) => {
        for (const menu of openMenus()) {
            if (!(event.target instanceof Node && menu.contains(event.target))) menu.open = false;
        }
    };
    document.addEventListener('click', closeOthers);
    document.addEventListener('focusin', closeOthers);
    document.addEventListener('keydown', event => {
        if (event.key !== 'Escape') return;
        for (const menu of openMenus()) {
            const hadFocus = menu.contains(document.activeElement);
            menu.open = false;
            if (hadFocus) menu.querySelector('summary')?.focus();
        }
    });
}
