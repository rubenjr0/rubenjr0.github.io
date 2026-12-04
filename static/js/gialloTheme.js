(() => {
    const lightSheet = document.querySelector('link[href*="giallo-light.css"]');
    const darkSheet = document.querySelector('link[href*="giallo-dark.css"]');
    if (!lightSheet || !darkSheet) return;

    const sync = (theme) => {
        const attr = document.documentElement.getAttribute('data-theme');
        const isDark = theme
            ? theme === 'dark'
            : attr === 'dark' ||
              (!attr && window.matchMedia('(prefers-color-scheme: dark)').matches);
        lightSheet.disabled = isDark;
        darkSheet.disabled = !isDark;
    };

    sync();
    window.addEventListener('themeChanged', (e) => sync(e.detail?.theme));
    window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
        if (!localStorage.getItem('theme')) sync();
    });
})();
