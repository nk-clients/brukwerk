<template>
  <NuxtPage />
</template>

<script setup lang="ts">
// Настройки сайта из админки — один раз на весь сайт (дальше useSite() берёт их из кеша)
await useSite()

useSiteHead()
</script>
