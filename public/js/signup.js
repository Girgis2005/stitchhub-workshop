// Load and render Turnstile CAPTCHA
(async function loadTurnstile() {
    try {
        const resp = await fetch('/api/turnstile-key');
        const data = await resp.json();
        if (data.siteKey) {
            // Wait for turnstile script to load
            const waitForTurnstile = setInterval(() => {
                if (typeof turnstile !== 'undefined') {
                    clearInterval(waitForTurnstile);
                    turnstile.render('#turnstileWidget', {
                        sitekey: data.siteKey,
                        theme: 'light'
                    });
                }
            }, 200);
        }
    } catch (e) {
        console.error('Failed to load turnstile');
    }
})();

// Password matching validation
document.getElementById('confirmPassword').addEventListener('input', function() {
    const password = document.getElementById('password').value;
    const confirmPassword = this.value;
    const errorMessage = document.getElementById('passwordError');

    if (confirmPassword && password !== confirmPassword) {
        errorMessage.textContent = currentLang === 'ar'
            ? 'كلمات المرور غير متطابقة'
            : 'Passwords do not match';
        errorMessage.style.display = 'block';
        errorMessage.className = 'error-message';
    } else if (confirmPassword && password === confirmPassword) {
        errorMessage.textContent = currentLang === 'ar'
            ? '✓ كلمات المرور متطابقة'
            : '✓ Passwords match';
        errorMessage.style.display = 'block';
        errorMessage.className = 'info-message';
    } else {
        errorMessage.style.display = 'none';
    }
});

// Signup Form Handler
document.getElementById('signupForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const email = document.getElementById('email').value;
    const username = document.getElementById('username').value;
    const phone = document.getElementById('phone').value;
    const password = document.getElementById('password').value;
    const confirmPassword = document.getElementById('confirmPassword').value;
    const submitBtn = document.getElementById('submitBtn');

    // Validate passwords match
    if (password !== confirmPassword) {
        toast.error(currentLang === 'ar' ? 'كلمات المرور غير متطابقة' : 'Passwords do not match');
        return;
    }

    // Validate password length
    if (password.length < 6) {
        toast.error(currentLang === 'ar' ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : 'Password must be at least 6 characters');
        return;
    }

    // Get Turnstile token
    const turnstileToken = document.querySelector('[name="cf-turnstile-response"]')?.value || '';

    setButtonLoading(submitBtn, true);

    try {
        const response = await fetch('/api/signup', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                email,
                username,
                phone,
                password,
                turnstileToken
            })
        });

        const data = await response.json();

        if (response.ok) {
            if (data.needsVerification) {
                toast.success(
                    currentLang === 'ar' ? 'تم إرسال كود التأكيد على الإيميل' : 'Verification code sent to your email',
                    currentLang === 'ar' ? 'تحقق من بريدك' : 'Check your email'
                );
                setTimeout(() => {
                    window.location.href = '/verify-email?email=' + encodeURIComponent(data.email);
                }, 1500);
            } else if (data.token) {
                localStorage.setItem('token', data.token);
                window.location.href = '/dashboard';
            }
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في إنشاء الحساب' : 'Error creating account'));
            setButtonLoading(submitBtn, false);
            if (typeof turnstile !== 'undefined') turnstile.reset();
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ، حاول مرة أخرى' : 'An error occurred, please try again');
        setButtonLoading(submitBtn, false);
        if (typeof turnstile !== 'undefined') turnstile.reset();
    }
});
