<script setup>
import { onMounted, ref } from 'vue';
import { api } from '../lib/api';
import { confirm } from '../lib/ui';

const props = defineProps({ albumId: String, albumName: String });
defineEmits(['close']);

const tab = ref('people');
const members = ref([]), links = ref([]);
const email = ref(''), role = ref('viewer'), memberDl = ref(false), allowDl = ref(false);
const busy = ref(false), err = ref(''), msg = ref(''), newUrl = ref(''), copied = ref(false);
const left = (d) => Math.max(0, Math.ceil((+new Date(d) - Date.now()) / 60000));

async function load() {
    try { const r = await api(`/albums/${props.albumId}/sharing`); members.value = r.members; links.value = r.links; }
    catch (e) { err.value = e.message; }
}
async function run(fn, ok) {
    err.value = msg.value = ''; busy.value = true;
    try { await fn(); if (ok) msg.value = ok; await load(); } catch (e) { err.value = e.message; }
    busy.value = false;
}
const add = () => run(async () => { await api(`/albums/${props.albumId}/members`, { method: 'POST', body: { email: email.value.trim(), role: role.value, download: memberDl.value } }); email.value = ''; }, 'Album shared.');
const setRole = (m, v) => run(() => api(`/albums/${props.albumId}/members/${m.id}`, { method: 'PATCH', body: { role: v } }));
const setDownload = (m, v) => run(() => api(`/albums/${props.albumId}/members/${m.id}`, { method: 'PATCH', body: { download: v } }));
async function removeMember(m) {
    if (!(await confirm({ title: `Stop sharing with ${m.name}?`, message: 'They will no longer see this album.', confirmText: 'Remove', danger: true }))) return;
    run(() => api(`/albums/${props.albumId}/members/${m.id}`, { method: 'DELETE' }), 'Person removed.');
}
const createLink = () => run(async () => { const r = await api(`/albums/${props.albumId}/links`, { method: 'POST', body: { allowDownload: allowDl.value } }); newUrl.value = r.url; copied.value = false; });
async function revoke(l) {
    if (!(await confirm({ title: 'Revoke this link?', message: 'Anyone who has it will lose access immediately.', confirmText: 'Revoke', danger: true }))) return;
    run(() => api(`/links/${l.id}`, { method: 'DELETE' }), 'Link revoked.');
}
async function copy() {
    try { await navigator.clipboard.writeText(newUrl.value); copied.value = true; } catch { document.getElementById('guest-link')?.select(); }
}
onMounted(load);
</script>

<template>
    <div class="fixed inset-0 z-40 grid place-items-center bg-black/50 p-4" @click.self="$emit('close')">
        <div class="max-h-[92dvh] w-full max-w-lg overflow-auto rounded-3xl bg-surface p-5 shadow-2xl sm:p-6">
            <div class="flex justify-between">
                <div><h2 class="text-2xl font-semibold">Share album</h2><p class="truncate text-sm text-muted">{{ albumName }}</p></div>
                <button aria-label="Close" @click="$emit('close')">✕</button>
            </div>
            <div class="my-4 flex gap-2">
                <button class="rounded-full px-4 py-1.5 text-sm font-medium" :style="tab === 'people' ? 'background:var(--a2);color:var(--a)' : 'background:var(--s2)'" @click="tab = 'people'">People</button>
                <button class="rounded-full px-4 py-1.5 text-sm font-medium" :style="tab === 'link' ? 'background:var(--a2);color:var(--a)' : 'background:var(--s2)'" @click="tab = 'link'">Guest link</button>
            </div>
            <p v-if="err" class="mb-3 text-sm text-red-600" role="alert">{{ err }}</p>
            <p v-if="msg" class="mb-3 text-sm text-emerald-600" role="status">{{ msg }}</p>

            <template v-if="tab === 'people'">
                <p class="mb-3 text-sm text-muted">Share with members of Album. Viewers can look at the photos. Editors can also change the album's details. Downloading is off unless you allow it for a person (location data removed).</p>
                <form class="flex flex-col gap-2 sm:flex-row" @submit.prevent="add">
                    <input v-model="email" type="email" required placeholder="Member's email address" class="field" />
                    <select v-model="role" class="field sm:!w-28"><option value="viewer">Viewer</option><option value="editor">Editor</option></select>
                    <button class="btn btn-p" :disabled="busy">Share</button>
                </form>
                <label class="mt-2 flex items-center gap-2 text-sm text-muted"><input v-model="memberDl" type="checkbox" /> Allow this person to download photos</label>
                <ul class="mt-4 divide-y divide-line text-sm">
                    <li v-for="m in members" :key="m.id" class="flex flex-wrap items-center gap-2 py-2.5">
                        <div class="min-w-0 basis-full sm:flex-1 sm:basis-0"><b class="block truncate font-medium">{{ m.name }}</b><span class="block truncate text-muted">{{ m.email }}</span></div>
                        <select :value="m.role" class="field !h-9 !w-32 flex-1 sm:flex-none" @change="setRole(m, $event.target.value)"><option value="viewer">Viewer</option><option value="editor">Editor</option></select>
                        <label class="flex items-center gap-1.5 text-muted"><input type="checkbox" :checked="!!m.download" :disabled="busy" @change="setDownload(m, $event.target.checked)" /> Download</label>
                        <button class="btn btn-d !h-9" :disabled="busy" @click="removeMember(m)">Remove</button>
                    </li>
                    <li v-if="!members.length" class="py-4 text-center text-muted">Not shared with anyone yet.</li>
                </ul>
            </template>

            <template v-else>
                <p class="mb-3 text-sm text-muted">Anyone with the link can view this album without signing in or entering a password. Every link stops working after <b>1 hour</b>. Guests never see locations or your other albums.</p>
                <label class="mb-3 flex items-center gap-2 text-sm"><input v-model="allowDl" type="checkbox" /> Allow guests to download photos (location data removed)</label>
                <button class="btn btn-p" :disabled="busy" @click="createLink">Create 1-hour link</button>
                <div v-if="newUrl" class="mt-4 rounded-xl border border-line bg-surface2 p-3 text-sm">
                    <p class="mb-2 text-muted">Copy it now. For your safety this link cannot be shown again.</p>
                    <div class="flex gap-2">
                        <input id="guest-link" :value="newUrl" readonly class="field !h-9 text-xs" @click="copy" />
                        <button :class="['btn !h-9 shrink-0', copied && '!border-emerald-500 !text-emerald-600']" @click="copy">{{ copied ? 'Copied ✓' : 'Copy' }}</button>
                    </div>
                </div>
                <h3 class="mb-1 mt-5 text-sm font-semibold text-muted">Active links</h3>
                <ul class="divide-y divide-line text-sm">
                    <li v-for="l in links" :key="l.id" class="flex items-center justify-between gap-2 py-2">
                        <span>{{ left(l.expiresAt) }} min left<span v-if="l.allowDownload" class="text-muted"> · downloads allowed</span></span>
                        <button class="btn btn-d !h-9" :disabled="busy" @click="revoke(l)">Revoke</button>
                    </li>
                    <li v-if="!links.length" class="py-3 text-muted">No active links.</li>
                </ul>
            </template>
        </div>
    </div>
</template>
