import { ref, computed, watch } from 'vue'

const STORAGE_KEY = 'app-theme'

const readStored = () => {
  try {
    const stored = localStorage.getItem(STORAGE_KEY)
    return stored === 'light' || stored === 'dark' ? stored : 'dark'
  } catch (e) {
    return 'dark'
  }
}

// Shared singleton state
const theme = ref(readStored())

watch(
  theme,
  (value) => {
    document.documentElement.dataset.theme = value
    try {
      localStorage.setItem(STORAGE_KEY, value)
    } catch (e) {
      // storage unavailable; theme still applies for this session
    }
  },
  { immediate: true }
)

export function useTheme() {
  const isDark = computed(() => theme.value === 'dark')

  const toggleTheme = () => {
    theme.value = isDark.value ? 'light' : 'dark'
  }

  return { theme, isDark, toggleTheme }
}
