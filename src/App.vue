<script setup lang="ts">
import { computed, nextTick, onMounted, ref, watchEffect } from 'vue'
import CoverSection from './components/cover/CoverSection.vue'
import InviteBody from './components/invite/InviteBody.vue'
import BottomNav from './components/sections/BottomNav.vue'
import VideoSection from './components/sections/VideoSection.vue'
import UnavailableScreen from './components/UnavailableScreen.vue'
import { usePreloadAssets } from './composables/usePreloadAssets'
import { useWedding } from './composables/useWedding'
import { DESIGN_MODE } from './lib/api'

const { wedding, loading, error, refetch, guestName, coupleNickname, quoteText, quoteVerse, leftCoverBg, blocked } = useWedding()
const { coverLoaded, preloadCover, preloadInviteBody } = usePreloadAssets()

const showLoading = computed(() => !DESIGN_MODE && loading.value && !wedding.value)
const showNetworkError = computed(() => !DESIGN_MODE && !loading.value && !wedding.value && !!error.value)

const isOpen = ref(false)
// The column cannot scroll while the cover owns the screen, or a stray wheel event
// scrolls the invitation behind it before it has been opened.
const isLocked = ref(true)
const contentVisible = ref(false)

const coupleName = coupleNickname

const leftBackgroundStyle = computed(() => {
  const img = leftCoverBg.value
  return img ? { backgroundImage: `url(${img})` } : {}
})

/*
 * The cover animates its layers in. Holding the reveal until they are decoded keeps a
 * real phone from assembling the scene out of half-loaded images.
 */
onMounted(async () => {
  await preloadCover()
  preloadInviteBody()
})

async function openInvitation() {
  isOpen.value = true
  await nextTick()
  requestAnimationFrame(() => {
    contentVisible.value = true
  })
}

/*
 * The lock has to sit on the document, not on the column. `.is-locked` clipped the
 * column at 100vh, but iOS Safari's 100vh is the toolbar-less height — taller than what
 * is actually on screen — so the page itself still scrolled by the height of the
 * toolbar and the invitation peeked out from under the cover.
 */
watchEffect(() => {
  document.documentElement.classList.toggle('is-cover-locked', isLocked.value)
})

function onSplashLeave() {
  isLocked.value = false
}
</script>

<template>
  <UnavailableScreen v-if="blocked" v-bind="blocked" />
  <div v-else-if="showLoading" class="loading-screen" role="status" aria-live="polite">
    <div class="loading-screen__inner">
      <div class="loading-screen__spinner" aria-hidden="true"></div>
      <p class="loading-screen__text">Memuat undangan...</p>
    </div>
  </div>
  <div v-else-if="showNetworkError" class="loading-screen" role="alert">
    <div class="loading-screen__inner">
      <p class="loading-screen__text">Koneksi kurang stabil, gagal memuat undangan.</p>
      <button type="button" class="loading-screen__retry" @click="refetch()">Coba Lagi</button>
    </div>
  </div>
  <main v-else class="app-shell">
    <!-- Desktop only: the invitation is a 430px column, this fills the rest. -->
    <div class="desktop-left-column" :style="leftBackgroundStyle">
      <div class="left-overlay"></div>
      <div class="left-content">
        <div class="left-header">
          <p class="left-subtitle">The Wedding Of</p>
          <h1 class="left-title">{{ coupleName }}</h1>
        </div>
        <div class="left-quote-container">
          <p class="left-quote">&ldquo;{{ quoteText }}&rdquo;</p>
          <span class="left-quote-verse">{{ quoteVerse }}</span>
        </div>
      </div>
    </div>

    <div class="desktop-right-column" :class="{ 'is-locked': isLocked }">
      <Transition name="splash" @after-leave="onSplashLeave">
        <CoverSection
          v-if="!isOpen"
          :guest-name="guestName"
          :couple-name="coupleName"
          :ready="coverLoaded"
          @open="openInvitation"
        />
      </Transition>

      <div
        v-show="isOpen"
        id="invite"
        class="invitation-content"
        :class="{ 'is-visible': contentVisible }"
      >
        <VideoSection />
        <InviteBody />
      </div>

      <BottomNav v-if="isOpen" />
    </div>
  </main>
</template>

<style>
.loading-screen {
  min-height: 100dvh;
  width: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--wine, #530915);
  color: var(--gold-bright, #eed891);
  padding: 24px;
  text-align: center;
}

.loading-screen__inner {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 16px;
}

.loading-screen__spinner {
  width: 36px;
  height: 36px;
  border-radius: 50%;
  border: 2.5px solid rgba(238, 216, 145, 0.25);
  border-top-color: var(--gold-bright, #eed891);
  animation: loading-spin 0.85s linear infinite;
}

.loading-screen__text {
  margin: 0;
  font-family: var(--font-serif, serif);
  font-style: italic;
  font-size: 16px;
  letter-spacing: 0.02em;
  color: var(--gold-bright, #eed891);
}

.loading-screen__retry {
  margin-top: 4px;
  padding: 8px 20px;
  border: 1px solid var(--gold-bright, #eed891);
  border-radius: 999px;
  background: transparent;
  color: var(--gold-bright, #eed891);
  font-family: var(--font-sans, sans-serif);
  font-size: 14px;
  cursor: pointer;
}

@keyframes loading-spin {
  to {
    transform: rotate(360deg);
  }
}

/*
 * The cover pushes past the viewer rather than sliding away — it reads as walking
 * through the gate into the garden, which then rises out of the blur behind it.
 */
.splash-leave-active {
  transition:
    opacity 2.2s cubic-bezier(0.4, 0, 0.2, 1),
    transform 2.4s cubic-bezier(0.16, 1, 0.3, 1),
    filter 2.2s cubic-bezier(0.4, 0, 0.2, 1) !important;
  will-change: opacity, transform, filter;
}

.splash-leave-to {
  opacity: 0 !important;
  transform: scale(1.16) !important;
  filter: blur(14px) !important;
}

/* Held back 0.8s so the cover has visibly receded before this rises to meet it. */
.invitation-content {
  opacity: 0;
  transform: translateY(28px) scale(0.965);
  filter: blur(10px);
  transition:
    opacity 2.3s cubic-bezier(0.16, 1, 0.3, 1) 0.8s,
    transform 2.7s cubic-bezier(0.16, 1, 0.3, 1) 0.8s,
    filter 2.3s cubic-bezier(0.16, 1, 0.3, 1) 0.8s;
  will-change: opacity, transform, filter;
}

.invitation-content.is-visible {
  opacity: 1;
  transform: translateY(0);
  filter: blur(0);
}

@media (prefers-reduced-motion: reduce) {
  .splash-leave-active,
  .invitation-content {
    transition: opacity 0.2s linear !important;
  }

  .splash-leave-to {
    transform: none !important;
    filter: none !important;
  }

  .invitation-content {
    transform: none;
    filter: none;
  }
}

@media (min-width: 1025px) {
  .app-shell {
    display: flex;
    flex-direction: row;
    width: 100vw;
    height: 100vh;
    overflow: hidden;
    background: #1a1a1a;
  }

  .desktop-left-column {
    display: flex;
    flex: 1;
    height: 100vh;
    position: relative;
    background-position: center;
    background-size: cover;
    background-repeat: no-repeat;
    background-color: var(--bg-body);
    color: #fff;
    overflow: hidden;
  }

  .left-overlay {
    position: absolute;
    inset: 0;
    background: rgba(0, 0, 0, 0.45);
    z-index: 1;
  }

  .left-content {
    position: relative;
    z-index: 2;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    height: 100%;
    width: 100%;
    padding: clamp(32px, 5vw, 60px);
  }

  .left-subtitle {
    margin-bottom: 16px;
    font-family: var(--font-script);
    font-size: 20px;
    letter-spacing: 0.06em;
    opacity: 0.9;
  }

  .left-title {
    margin: 0;
    font-family: var(--font-display);
    font-size: clamp(38px, 4.2vw, 56px);
    font-weight: 400;
    line-height: 1.15;
    letter-spacing: -0.04em;
    color: #f0d9a8;
  }

  .left-quote-container {
    max-width: clamp(320px, 35vw, 480px);
    margin-top: auto;
    margin-bottom: 40px;
  }

  .left-quote {
    margin-bottom: 12px;
    font-family: var(--font-serif);
    font-size: 15px;
    font-style: italic;
    line-height: 1.6;
    opacity: 0.9;
  }

  .left-quote-verse {
    font-family: var(--font-sans);
    font-size: 12px;
    font-weight: 700;
    letter-spacing: 0.05em;
    text-transform: uppercase;
    opacity: 0.8;
  }

  /* Exactly --card-max: the sheet fills it, so the art has no gutter beside it. */
  .desktop-right-column {
    width: var(--card-max);
    height: 100vh;
    overflow-x: hidden;
    overflow-y: auto;
    position: relative;
    background: var(--paper);
    box-shadow: -8px 0 32px rgba(0, 0, 0, 0.3);
  }

  .desktop-right-column.is-locked {
    overflow: hidden !important;
  }
}

@media (max-width: 1024px) {
  .app-shell {
    width: 100%;
    overflow-x: hidden;
  }

  .desktop-left-column {
    display: none;
  }

  .desktop-right-column {
    width: 100%;
    max-width: 100%;
    overflow-x: hidden;
    position: relative;
    background: var(--paper);
  }

  .desktop-right-column.is-locked {
    overflow: hidden !important;
    height: 100dvh;
  }
}
</style>
