(() => {
    const images = document.querySelectorAll('article .body img:not(.inline)');
    if (!images.length) return;

    const dialog = document.createElement('dialog');
    dialog.className = 'image-lightbox';
    dialog.setAttribute('aria-label', 'Expanded image view');

    const figure = document.createElement('figure');
    const img = document.createElement('img');
    const caption = document.createElement('figcaption');

    figure.append(img, caption);
    dialog.appendChild(figure);
    document.body.appendChild(dialog);

    const close = () => {
        if (dialog.open) dialog.close();
    };

    dialog.addEventListener('click', close);

    images.forEach((el) => {
        // Don't hijack images wrapped in links.
        if (el.closest('a')) return;

        el.addEventListener('click', () => {
            img.src = el.currentSrc || el.src;
            img.alt = el.alt || '';
            caption.textContent = el.alt || '';
            caption.hidden = !el.alt;
            dialog.showModal();
        });
    });
})();
