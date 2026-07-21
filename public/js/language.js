// Language Management
let currentLang = localStorage.getItem('language') || 'ar';

// Initialize language on page load
document.addEventListener('DOMContentLoaded', function() {
    switchLanguage(currentLang);
});

function switchLanguage(lang) {
    currentLang = lang;
    localStorage.setItem('language', lang);

    // Update HTML attributes
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';

    // Update active button
    document.querySelectorAll('.language-switcher button').forEach(btn => {
        btn.classList.remove('active');
    });
    document.getElementById(`btn-${lang}`).classList.add('active');

    // Update all translatable elements
    document.querySelectorAll('[data-ar][data-en]').forEach(element => {
        const text = element.getAttribute(`data-${lang}`);

        if (element.tagName === 'INPUT' || element.tagName === 'TEXTAREA') {
            element.placeholder = text;
        } else if (element.tagName === 'TITLE') {
            document.title = text;
        } else {
            element.textContent = text;
        }
    });

    // Update placeholders separately
    document.querySelectorAll('[data-placeholder-ar][data-placeholder-en]').forEach(element => {
        element.placeholder = element.getAttribute(`data-placeholder-${lang}`);
    });
}
