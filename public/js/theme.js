// Theme Color Picker
const themeColors = [
    { name: 'black', color: '#1e1e1e', dark: '#111111' },
    { name: 'purple', color: '#5b5fe3', dark: '#4a4ed1' },
    { name: 'red', color: '#ef4444', dark: '#dc2626' },
    { name: 'crimson', color: '#dc143c', dark: '#b91030' },
    { name: 'green', color: '#10b981', dark: '#059669' },
    { name: 'emerald', color: '#059669', dark: '#047857' },
    { name: 'lime', color: '#84cc16', dark: '#65a30d' },
    { name: 'blue', color: '#3b82f6', dark: '#2563eb' },
    { name: 'sky', color: '#0ea5e9', dark: '#0284c7' },
    { name: 'navy', color: '#1e3a8a', dark: '#172554' },
    { name: 'orange', color: '#f97316', dark: '#ea580c' },
    { name: 'amber', color: '#f59e0b', dark: '#d97706' },
    { name: 'pink', color: '#ec4899', dark: '#db2777' },
    { name: 'rose', color: '#f43f5e', dark: '#e11d48' },
    { name: 'fuchsia', color: '#d946ef', dark: '#c026d3' },
    { name: 'teal', color: '#14b8a6', dark: '#0d9488' },
    { name: 'cyan', color: '#06b6d4', dark: '#0891b2' },
    { name: 'indigo', color: '#6366f1', dark: '#4f46e5' },
    { name: 'violet', color: '#8b5cf6', dark: '#7c3aed' },
    { name: 'gold', color: '#c8a62e', dark: '#a88c1f' },
    { name: 'brown', color: '#92400e', dark: '#78350f' },
    { name: 'maroon', color: '#831843', dark: '#701a36' },
    { name: 'slate', color: '#475569', dark: '#334155' },
    { name: 'gray', color: '#6b7280', dark: '#4b5563' },
];

// Apply saved theme on load
(function() {
    const saved = localStorage.getItem('themeColor');
    if (saved) {
        const theme = themeColors.find(t => t.name === saved);
        if (theme) {
            document.documentElement.style.setProperty('--primary-color', theme.color);
            document.documentElement.style.setProperty('--primary-dark', theme.dark);
        }
    }
})();

// Create theme picker UI
document.addEventListener('DOMContentLoaded', function() {
    // Create the picker container
    const picker = document.createElement('div');
    picker.className = 'theme-picker';

    // Toggle button
    const toggleBtn = document.createElement('button');
    toggleBtn.className = 'theme-toggle-btn';
    toggleBtn.innerHTML = '🎨';
    toggleBtn.title = 'Change Theme Color';
    toggleBtn.onclick = function(e) {
        e.stopPropagation();
        colorsPanel.classList.toggle('show');
    };

    // Colors panel
    const colorsPanel = document.createElement('div');
    colorsPanel.className = 'theme-colors';

    const savedTheme = localStorage.getItem('themeColor') || 'purple';

    themeColors.forEach(theme => {
        const btn = document.createElement('button');
        btn.className = 'theme-color-btn' + (theme.name === savedTheme ? ' active' : '');
        btn.style.background = theme.color;
        btn.title = theme.name;
        btn.onclick = function(e) {
            e.stopPropagation();
            // Apply color
            document.documentElement.style.setProperty('--primary-color', theme.color);
            document.documentElement.style.setProperty('--primary-dark', theme.dark);
            localStorage.setItem('themeColor', theme.name);

            // Update active state
            colorsPanel.querySelectorAll('.theme-color-btn').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');

            // Update toggle button color
            toggleBtn.style.borderColor = theme.color;
            toggleBtn.style.background = theme.color;

            // Close panel
            colorsPanel.classList.remove('show');
        };
        colorsPanel.appendChild(btn);
    });

    picker.appendChild(toggleBtn);
    picker.appendChild(colorsPanel);
    document.body.appendChild(picker);

    // Close on click outside
    document.addEventListener('click', function() {
        colorsPanel.classList.remove('show');
    });
});
