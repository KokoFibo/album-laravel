<script setup>
import { Head, router } from '@inertiajs/vue3';
import { computed, ref } from 'vue';
import { cap, day, statusStyle } from '../../lib/format';

const GB = 1073741824;
const props = defineProps({ members: Array });
const q = ref(''), f = ref('All'), sel = ref(null), dName = ref(''), dQuota = ref(1), del = ref('');
const shown = computed(() => props.members.filter((m) => (f.value === 'All' || m.status === f.value.toLowerCase()) && (m.name + ' ' + m.email).toLowerCase().includes(q.value.trim().toLowerCase())));
const cur = computed(() => props.members.find((m) => m.id === sel.value));
const open = (m) => { sel.value = m.id; dName.value = m.name; dQuota.value = Math.max(1, Math.round(m.quota / GB)); del.value = ''; };
const opts = { preserveScroll: true, onSuccess: () => (sel.value = null) };
const save = () => router.patch(`/admin/members/${cur.value.id}`, { name: dName.value, quotaGB: Number(dQuota.value) }, opts);
const toggle = () => router.patch(`/admin/members/${cur.value.id}`, { status: cur.value.status === 'active' ? 'suspended' : 'active' }, opts);
const remove = () => router.delete(`/admin/members/${cur.value.id}`, opts);
</script>

<template>
    <Head title="Members" />
    <div class="mb-4 flex flex-wrap gap-2"><input v-model="q" placeholder="Search by name or email" class="field max-w-xs" />
        <select v-model="f" class="field w-40"><option>All</option><option>Active</option><option>Suspended</option></select></div>
    <div class="overflow-x-auto rounded-2xl border border-line bg-surface"><table class="rtable w-full text-left text-sm">
        <thead class="text-muted"><tr><th class="p-3">Member</th><th>Status</th><th>Storage</th><th>Created</th><th>Last activity</th></tr></thead>
        <tbody><tr v-for="m in shown" :key="m.id" class="cursor-pointer border-t border-line hover:bg-surface2" @click="open(m)">
            <td data-primary class="p-3"><b class="font-medium">{{ m.name }}</b><div class="text-muted">{{ m.email }}</div></td>
            <td data-label="Status"><span :class="['pill', statusStyle[cap(m.status)]]">{{ cap(m.status) }}</span></td>
            <td data-label="Storage">{{ (m.used / GB).toFixed(1) }} / {{ Math.round(m.quota / GB) }} GB</td><td data-label="Created">{{ day(m.createdAt) }}</td><td data-label="Last activity">{{ day(m.lastActive) }}</td></tr>
            <tr v-if="!shown.length"><td colspan="5" class="p-8 text-center text-muted">No members match your search.</td></tr></tbody></table></div>

    <div v-if="cur" class="fixed inset-0 z-40 flex justify-end bg-black/40" @click.self="sel = null"><div class="w-full max-w-md overflow-auto bg-surface p-6">
        <div class="flex justify-between"><h2 class="text-2xl font-semibold">Member details</h2><button aria-label="Close" @click="sel = null">✕</button></div>
        <label class="mt-5 block text-sm font-medium">Display name<input v-model="dName" class="field mt-1.5" maxlength="80" /></label>
        <p class="mt-3 text-sm text-muted">{{ cur.email }} · created {{ day(cur.createdAt) }} · last active {{ day(cur.lastActive) }}</p>
        <label class="mt-4 block text-sm font-medium">Storage quota (GB)<input v-model.number="dQuota" type="number" min="1" class="field mt-1.5" /></label>
        <div class="my-3 h-2 rounded-full bg-line"><div class="h-full rounded-full bg-accent" :style="{ width: Math.min(100, (cur.used / (cur.quota || 1)) * 100) + '%' }" /></div>
        <p class="text-sm text-muted">{{ (cur.used / GB).toFixed(1) }} GB used. Only totals are visible to administrators.</p>
        <div v-if="cur.role !== 'super_admin'" class="mt-5 flex gap-2"><button class="btn" @click="toggle">{{ cur.status === 'active' ? 'Suspend' : 'Activate' }}</button><button class="btn btn-p" @click="save">Save</button></div>
        <p v-else class="mt-5 text-sm text-muted">Super Admin accounts are managed from the database.</p>
        <div v-if="cur.role !== 'super_admin'" class="mt-8 rounded-xl border border-red-500/30 p-4"><h3 class="font-semibold text-red-600">Delete account</h3><p class="my-2 text-sm text-muted">Type <b>DELETE</b> to confirm. This permanently removes the member and their library.</p>
            <input v-model="del" class="field" /><button class="btn btn-d mt-2" :disabled="del !== 'DELETE'" @click="remove">Delete member</button></div></div></div>
</template>
