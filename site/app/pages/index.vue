<template>
  <!-- Заглушка: дизайн главной верстается под клиента. Данные — useSite(), usePage('home'), useServices()… (см. @nk/nuxt) -->
  <main>
    <h1>{{ site?.name }}</h1>
  </main>
</template>

<script setup lang="ts">
const { data: site } = useSite()

useSeo(() => ({ title: site.value?.name, fullTitle: true }))
</script>
