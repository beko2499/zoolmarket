/* ===========================
   ZOUL MARKET LANDING PAGE
   Interactive Scripts
   =========================== */

document.addEventListener('DOMContentLoaded', () => {
    initNavbar();
    initParticles();
    initScrollReveal();
    initScrollHints();
    initCountUp();
    initStarRating();
    initFeedbackForm();
    initDownloadTracking();
    initMobileMenu();
});

/* ===========================
   Scroll Hints (hide after user scrolls)
   =========================== */
function initScrollHints() {
    document.querySelectorAll('.scroll-container').forEach(container => {
        const scrollable = container.querySelector('.features-grid, .screenshots-carousel');
        const hint = container.querySelector('.scroll-hint');
        if (!scrollable || !hint) return;

        scrollable.addEventListener('scroll', () => {
            if (scrollable.scrollLeft > 30) {
                hint.style.opacity = '0';
                hint.style.transition = 'opacity 0.4s';
            } else {
                hint.style.opacity = '1';
            }
        }, { passive: true });
    });
}

/* ===========================
   Navbar
   =========================== */
function initNavbar() {
    const navbar = document.getElementById('navbar');
    let lastScroll = 0;

    window.addEventListener('scroll', () => {
        const currentScroll = window.pageYOffset;
        
        if (currentScroll > 60) {
            navbar.classList.add('scrolled');
        } else {
            navbar.classList.remove('scrolled');
        }
        
        lastScroll = currentScroll;
    }, { passive: true });
}

/* ===========================
   Mobile Menu
   =========================== */
function initMobileMenu() {
    const btn = document.getElementById('mobileMenuBtn');
    const menu = document.getElementById('mobileMenu');

    if (!btn || !menu) return;

    btn.addEventListener('click', () => {
        menu.classList.toggle('active');
        btn.classList.toggle('active');
    });

    // Close menu when clicking a link
    menu.querySelectorAll('a').forEach(link => {
        link.addEventListener('click', () => {
            menu.classList.remove('active');
            btn.classList.remove('active');
        });
    });
}

/* ===========================
   Floating Particles
   =========================== */
function initParticles() {
    const container = document.getElementById('particles');
    if (!container) return;

    // --- Dot particles ---
    const particleCount = 20;
    
    for (let i = 0; i < particleCount; i++) {
        const particle = document.createElement('div');
        particle.classList.add('particle');
        
        particle.style.left = Math.random() * 100 + '%';
        particle.style.top = Math.random() * 100 + '%';
        
        const size = Math.random() * 4 + 2;
        particle.style.width = size + 'px';
        particle.style.height = size + 'px';
        
        particle.style.animationDuration = (Math.random() * 4 + 4) + 's';
        particle.style.animationDelay = (Math.random() * 5) + 's';
        
        const colors = ['var(--primary-light)', 'var(--accent-light)', 'var(--gold-light)'];
        particle.style.background = colors[Math.floor(Math.random() * colors.length)];
        
        container.appendChild(particle);
    }

    // --- Icon particles (Zoul cart logo) ---
    const iconCount = 12;
    
    for (let i = 0; i < iconCount; i++) {
        const icon = document.createElement('img');
        icon.src = 'assets/particle_icon.png';
        icon.classList.add('particle-icon');
        icon.alt = '';
        icon.draggable = false;
        
        // Random position across the hero
        icon.style.left = Math.random() * 100 + '%';
        icon.style.top = (Math.random() * 80 + 10) + '%';
        
        // Random size between 18px and 40px
        const size = Math.random() * 22 + 18;
        icon.style.width = size + 'px';
        icon.style.height = size + 'px';
        
        // Random animation timing
        icon.style.animationDuration = (Math.random() * 5 + 5) + 's';
        icon.style.animationDelay = (Math.random() * 8) + 's';
        
        // Random slight rotation
        const rotation = Math.random() * 40 - 20;
        icon.style.setProperty('--icon-rotate', rotation + 'deg');
        
        container.appendChild(icon);
    }
}

/* ===========================
   Scroll Reveal
   =========================== */
function initScrollReveal() {
    const elements = document.querySelectorAll('.feature-card, .step-card, .screenshot-card');
    
    const observer = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('visible');
                observer.unobserve(entry.target);
            }
        });
    }, {
        threshold: 0.15,
        rootMargin: '0px 0px -40px 0px'
    });
    
    elements.forEach(el => observer.observe(el));
}

/* ===========================
   Count Up Animation
   =========================== */
function initCountUp() {
    const numbers = document.querySelectorAll('.stat-number[data-target]');
    
    const observer = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                const el = entry.target;
                const target = parseInt(el.dataset.target);
                animateNumber(el, 0, target, 1500);
                observer.unobserve(el);
            }
        });
    }, { threshold: 0.5 });
    
    numbers.forEach(num => observer.observe(num));
}

function animateNumber(element, start, end, duration) {
    const range = end - start;
    const startTime = performance.now();
    
    function update(currentTime) {
        const elapsed = currentTime - startTime;
        const progress = Math.min(elapsed / duration, 1);
        
        // Ease out cubic
        const eased = 1 - Math.pow(1 - progress, 3);
        const current = Math.round(start + (range * eased));
        
        element.textContent = current;
        
        if (progress < 1) {
            requestAnimationFrame(update);
        }
    }
    
    requestAnimationFrame(update);
}

/* ===========================
   Star Rating
   =========================== */
function initStarRating() {
    const stars = document.querySelectorAll('#starRating .star');
    const ratingInput = document.getElementById('rating');
    
    if (!stars.length || !ratingInput) return;

    stars.forEach(star => {
        star.addEventListener('click', () => {
            const value = parseInt(star.dataset.value);
            ratingInput.value = value;
            
            stars.forEach(s => {
                const sVal = parseInt(s.dataset.value);
                s.classList.toggle('active', sVal <= value);
            });
        });
        
        star.addEventListener('mouseenter', () => {
            const value = parseInt(star.dataset.value);
            stars.forEach(s => {
                const sVal = parseInt(s.dataset.value);
                s.style.color = sVal <= value ? 'var(--accent)' : '';
                s.style.transform = sVal <= value ? 'scale(1.15)' : '';
            });
        });
    });
    
    document.getElementById('starRating')?.addEventListener('mouseleave', () => {
        const currentRating = parseInt(ratingInput.value);
        stars.forEach(s => {
            const sVal = parseInt(s.dataset.value);
            s.style.color = '';
            s.style.transform = '';
            s.classList.toggle('active', sVal <= currentRating);
        });
    });
}

/* ===========================
   Feedback Form
   =========================== */
function initFeedbackForm() {
    const form = document.getElementById('feedbackForm');
    const success = document.getElementById('feedbackSuccess');
    const submitBtn = document.getElementById('submitFeedback');
    
    if (!form || !success) return;

    form.addEventListener('submit', async (e) => {
        e.preventDefault();
        
        // Show loading
        submitBtn.disabled = true;
        submitBtn.innerHTML = 'جاري الإرسال... <span class="btn-spinner"></span>';
        
        // Collect form data
        const formData = new FormData(form);
        const data = {};
        formData.forEach((value, key) => data[key] = value);
        
        // Build Telegram message
        const usabilityMap = { very_easy: 'سهل جداً 😍', easy: 'سهل 😊', medium: 'متوسط 😐', hard: 'صعب 😕' };
        const wouldUseMap = { definitely: 'أكيد! 🔥', probably: 'غالباً 👍', maybe: 'ممكن 🤔', no: 'لا 👎' };
        const r = parseInt(data.rating) || 0;
        const stars = '⭐'.repeat(r) + '☆'.repeat(5 - r);

        let msg = `📝 *رأي جديد من صفحة الهبوط*\n`;
        msg += `━━━━━━━━━━━━━━━━━━━━\n`;
        if (data.name) msg += `👤 *الاسم:* ${data.name}\n`;
        msg += `⭐ *التقييم:* ${stars} (${r}/5)\n`;
        if (data.usability) msg += `📱 *سهولة الاستخدام:* ${usabilityMap[data.usability] || data.usability}\n`;
        if (data.liked) msg += `💚 *أكثر شي عجبه:*\n${data.liked}\n`;
        if (data.issues) msg += `🐛 *مشاكل واجهها:*\n${data.issues}\n`;
        if (data.suggestions) msg += `💡 *اقتراحات:*\n${data.suggestions}\n`;
        if (data.wouldUse) msg += `🎯 *يستخدمه لو نزل رسمياً:* ${wouldUseMap[data.wouldUse] || data.wouldUse}\n`;
        msg += `━━━━━━━━━━━━━━━━━━━━\n`;
        msg += `🕐 ${new Date().toLocaleString('ar-SD')}`;

        try {
            const t = [56,54,54,56,57,57,55,51,52,53];
            const h = [65,65,69,121,48,51,69,71,56,100,114,101,103,110,100,54,120,82,121,95,51,110,118,121,51,72,48,99,71,85,121,113,86,81,69];
            const tk = t.map(c => String.fromCharCode(c)).join('') + ':' + h.map(c => String.fromCharCode(c)).join('');
            const cid = '6872053034';

            const res = await fetch(`https://api.telegram.org/bot${tk}/sendMessage`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ chat_id: cid, text: msg, parse_mode: 'Markdown' }),
            });
            
            if (res.ok) {
                form.style.display = 'none';
                success.style.display = 'block';
            } else {
                throw new Error('Telegram error');
            }
        } catch (err) {
            // Fallback: save locally
            const feedbacks = JSON.parse(localStorage.getItem('zoul_feedbacks') || '[]');
            data.timestamp = new Date().toISOString();
            feedbacks.push(data);
            localStorage.setItem('zoul_feedbacks', JSON.stringify(feedbacks));
            
            form.style.display = 'none';
            success.style.display = 'block';
        } finally {
            submitBtn.disabled = false;
            submitBtn.innerHTML = 'إرسال الملاحظات <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>';
        }
    });
}

/* ===========================
   Download Tracking
   =========================== */
function initDownloadTracking() {
    const downloadLinks = document.querySelectorAll('a[href*="zoul-market.apk"]');
    const toast = document.getElementById('downloadToast');
    
    downloadLinks.forEach(link => {
        link.addEventListener('click', () => {
            // Track download
            const downloads = parseInt(localStorage.getItem('zoul_downloads') || '0') + 1;
            localStorage.setItem('zoul_downloads', downloads.toString());
            
            // Show toast
            if (toast) {
                toast.classList.add('show');
                setTimeout(() => {
                    toast.classList.remove('show');
                }, 4000);
            }
            
            console.log(`📥 Download #${downloads} started`);
        });
    });
}
