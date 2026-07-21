// Login Form Handler
document.getElementById('loginForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const emailOrPhone = document.getElementById('emailOrPhone').value;
    const password = document.getElementById('password').value;
    const rememberMe = document.getElementById('rememberMe').checked;
    const submitBtn = this.querySelector('.btn-submit');

    setButtonLoading(submitBtn, true);

    try {
        const response = await fetch('/api/login', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                emailOrPhone,
                password,
                rememberMe
            })
        });

        const data = await response.json();

        if (response.ok) {
            // Save token to localStorage
            localStorage.setItem('token', data.token);

            // Success - redirect to dashboard or home
            toast.success(
                currentLang === 'ar' ? 'تم تسجيل الدخول بنجاح!' : 'Login successful!',
                currentLang === 'ar' ? 'مرحباً بك' : 'Welcome'
            );
            setTimeout(() => {
                window.location.href = '/dashboard';
            }, 1000);
        } else if (data.needsVerification) {
            toast.error(
                currentLang === 'ar' ? 'الحساب غير مفعل. تحقق من بريدك' : 'Account not verified. Check your email'
            );
            setTimeout(() => {
                window.location.href = '/verify-email?email=' + encodeURIComponent(data.email);
            }, 1500);
        } else {
            // Error - show message
            toast.error(
                data.message || (currentLang === 'ar' ? 'خطأ في تسجيل الدخول' : 'Login error')
            );
            setButtonLoading(submitBtn, false);
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(
            currentLang === 'ar' ? 'حدث خطأ، حاول مرة أخرى' : 'An error occurred, please try again'
        );
        setButtonLoading(submitBtn, false);
    }
});
