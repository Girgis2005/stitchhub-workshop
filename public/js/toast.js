// Toast Notification System

class ToastManager {
    constructor() {
        this.container = null;
        this.init();
    }

    init() {
        // Create toast container if it doesn't exist
        if (!document.querySelector('.toast-container')) {
            this.container = document.createElement('div');
            this.container.className = 'toast-container';
            document.body.appendChild(this.container);
        } else {
            this.container = document.querySelector('.toast-container');
        }
    }

    show(options) {
        const {
            type = 'info',
            title = '',
            message = '',
            duration = 3000,
            icon = null
        } = options;

        const toast = document.createElement('div');
        toast.className = `toast ${type}`;

        // Icon mapping
        const icons = {
            success: '✓',
            error: '✕',
            warning: '⚠',
            info: 'ℹ'
        };

        const toastIcon = icon || icons[type];

        toast.innerHTML = `
            <div class="toast-icon">${toastIcon}</div>
            <div class="toast-content">
                ${title ? `<div class="toast-title">${title}</div>` : ''}
                <div class="toast-message">${message}</div>
            </div>
            <button class="toast-close">×</button>
            <div class="toast-progress"></div>
        `;

        this.container.appendChild(toast);

        // Close button
        const closeBtn = toast.querySelector('.toast-close');
        closeBtn.addEventListener('click', () => this.remove(toast));

        // Auto remove after duration
        if (duration > 0) {
            setTimeout(() => this.remove(toast), duration);
        }

        return toast;
    }

    remove(toast) {
        toast.classList.add('removing');
        setTimeout(() => {
            if (toast.parentElement) {
                toast.parentElement.removeChild(toast);
            }
        }, 400);
    }

    success(message, title = null) {
        return this.show({
            type: 'success',
            title: title || (currentLang === 'ar' ? 'نجح' : 'Success'),
            message
        });
    }

    error(message, title = null) {
        return this.show({
            type: 'error',
            title: title || (currentLang === 'ar' ? 'خطأ' : 'Error'),
            message
        });
    }

    warning(message, title = null) {
        return this.show({
            type: 'warning',
            title: title || (currentLang === 'ar' ? 'تحذير' : 'Warning'),
            message
        });
    }

    info(message, title = null) {
        return this.show({
            type: 'info',
            title: title || (currentLang === 'ar' ? 'معلومات' : 'Info'),
            message
        });
    }
}

// Create global toast instance
const toast = new ToastManager();
