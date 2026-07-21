let step = 1; // 1: email, 2: code + password

// Setup verification inputs
function setupVerificationInputs() {
    const inputs = document.querySelectorAll('.verification-digit');

    inputs.forEach((input, index) => {
        input.addEventListener('input', function() {
            this.value = this.value.replace(/[^0-9]/g, '');
            if (this.value && index < inputs.length - 1) {
                inputs[index + 1].focus();
            }
        });

        input.addEventListener('keydown', function(e) {
            if (e.key === 'Backspace' && !this.value && index > 0) {
                inputs[index - 1].focus();
            }
        });

        input.addEventListener('paste', function(e) {
            e.preventDefault();
            const pasteData = e.clipboardData.getData('text').replace(/[^0-9]/g, '');
            if (pasteData.length === 6) {
                inputs.forEach((inp, i) => {
                    inp.value = pasteData[i] || '';
                });
                inputs[5].focus();
            }
        });
    });
}

function getVerificationCode() {
    const inputs = document.querySelectorAll('.verification-digit');
    return Array.from(inputs).map(input => input.value).join('');
}

document.getElementById('forgotPasswordForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const submitBtn = document.getElementById('submitBtn');
    const email = document.getElementById('email').value;

    setButtonLoading(submitBtn, true);

    if (step === 1) {
        // Step 1: Request reset code
        try {
            const response = await fetch('/api/forgot-password', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ emailOrPhone: email })
            });

            const data = await response.json();

            if (response.ok) {
                // Show code if email failed (development mode)
                let message = currentLang === 'ar'
                    ? 'تم إرسال رمز الاستعادة إلى بريدك الإلكتروني'
                    : 'Reset code sent to your email';

                if (data.devCode) {
                    message = currentLang === 'ar'
                        ? `رمز الاستعادة: ${data.devCode}`
                        : `Reset code: ${data.devCode}`;
                    console.log(`📧 Reset Code: ${data.devCode}`);
                }

                toast.success(
                    message,
                    currentLang === 'ar' ? 'رمز الاستعادة' : 'Reset Code'
                );

                // Move to step 2
                step = 2;
                document.getElementById('emailGroup').style.display = 'none';
                document.getElementById('codeGroup').style.display = 'block';
                document.getElementById('passwordGroup').style.display = 'block';
                document.getElementById('confirmGroup').style.display = 'block';

                submitBtn.textContent = currentLang === 'ar' ? 'تغيير كلمة المرور' : 'Reset Password';
                setupVerificationInputs();

                // Make email readonly
                document.getElementById('email').readOnly = true;

                setTimeout(() => {
                    document.querySelector('.verification-digit').focus();
                }, 500);
            } else {
                toast.error(data.message || (currentLang === 'ar' ? 'خطأ في إرسال الرمز' : 'Error sending code'));
            }
        } catch (error) {
            toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
        }

        setButtonLoading(submitBtn, false);
    } else if (step === 2) {
        // Step 2: Reset password
        const code = getVerificationCode();
        const newPassword = document.getElementById('newPassword').value;
        const confirmPassword = document.getElementById('confirmPassword').value;

        if (code.length !== 6) {
            toast.error(currentLang === 'ar' ? 'أدخل رمز التحقق المكون من 6 أرقام' : 'Enter the 6-digit code');
            setButtonLoading(submitBtn, false);
            return;
        }

        if (newPassword.length < 6) {
            toast.error(currentLang === 'ar' ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : 'Password must be at least 6 characters');
            setButtonLoading(submitBtn, false);
            return;
        }

        if (newPassword !== confirmPassword) {
            toast.error(currentLang === 'ar' ? 'كلمات المرور غير متطابقة' : 'Passwords do not match');
            setButtonLoading(submitBtn, false);
            return;
        }

        try {
            const response = await fetch('/api/reset-password', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    emailOrPhone: email,
                    code: code,
                    newPassword: newPassword
                })
            });

            const data = await response.json();

            if (response.ok) {
                toast.success(
                    currentLang === 'ar' ? 'تم تغيير كلمة المرور بنجاح!' : 'Password changed successfully!',
                    currentLang === 'ar' ? 'نجح' : 'Success'
                );
                setTimeout(() => {
                    window.location.href = '/login';
                }, 1500);
            } else {
                toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تغيير كلمة المرور' : 'Error resetting password'));
                setButtonLoading(submitBtn, false);
            }
        } catch (error) {
            toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
            setButtonLoading(submitBtn, false);
        }
    }
});
