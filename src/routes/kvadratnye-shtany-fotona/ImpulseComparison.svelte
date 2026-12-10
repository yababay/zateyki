<script>
	import '#lib/styles/widget.scss';

	let mode = $state('steamboat'); // 'steamboat' | 'shot' | 'photon'
	let progress = $state(0);
	let isPlaying = $state(false);

	const W = 640;
	const H = 290;
	const WATER_Y = 205;
	const IMPACT_T = 0.42;
	const BASE_BOAT_X = 330;

	const configs = {
		steamboat: {
			title: 'Пароход «Ласточка» (1 000 т)',
			subtitle: 'Медленный таран: v ≈ 0,045 м/с',
			momentum: '44 721 кг·м/с',
			boatSpeed: '179 м/с (≈ 644 км/ч!)',
			accent: 'var(--w-accent-cold)',
			summary: 'От мощного толчка Мазай и двое зайцев повалились на дно лодки, а один косой всё же плюхнулся в воду — но благополучно держится на плаву!'
		},
		shot: {
			title: 'Заряд дроби (35 г)',
			subtitle: 'Быстрые дробины: v ≈ 239 м/с',
			momentum: '8,37 кг·м/с',
			boatSpeed: '0,033 м/с (3,3 см/с)',
			accent: 'var(--w-accent)',
			summary: 'Импульс в 5 300 раз меньше: дробины увязли в дубовом щите, лодка чуть качнулась, все остались сухими.'
		},
		photon: {
			title: 'Вспышка света (E = 1000 Дж)',
			subtitle: 'Предельная скорость c ≈ 300 000 км/с',
			momentum: '3,34 × 10⁻⁶ кг·м/с',
			boatSpeed: '1,3 × 10⁻⁸ м/с (13 нм/с)',
			accent: 'var(--w-accent-err)',
			summary: 'Максимальная скорость съела почти весь импульс (p = E/c): лодка стоит как вкопанная.'
		}
	};

	let scene = $derived.by(() => {
		const hit = progress >= IMPACT_T;
		const preT = Math.min(1, progress / IMPACT_T);
		const postT = hit ? (progress - IMPACT_T) / (1 - IMPACT_T) : 0;

		let boatX = BASE_BOAT_X;
		let boatTilt = 0;
		let actorX = 70;
		let splash = false;
		let mazayOffset = { x: 0, y: 0, rot: 0 };
		let haresOffset = [
			{ x: 0, y: 0, rot: 0, swimming: false },
			{ x: 0, y: 0, rot: 0, swimming: false },
			{ x: 0, y: 0, rot: 0, swimming: false }
		];

		if (mode === 'steamboat') {
			actorX = 95 + preT * 90 + postT * 28;
			if (hit) {
				boatX = BASE_BOAT_X + postT * 230;
				boatTilt = -Math.sin(Math.min(1, postT * 2) * Math.PI) * 14;
				const fallT = Math.min(1, postT * 1.6);

				// Мазай зашатался и повалился назад на дно лодки
				mazayOffset = {
					x: -fallT * 12,
					y: fallT * 10,
					rot: -fallT * 68
				};

				// Первый заяц по дуге падает в воду и плывёт на поверхности
				const swimPhase = Math.max(0, (postT - 0.35) / 0.65);
				splash = postT > 0.35;
				haresOffset = [
					{
						x: -Math.min(1, postT * 1.4) * 135,
						y: postT < 0.35
							? (postT / 0.35) * 26 - Math.sin((postT / 0.35) * Math.PI) * 22
							: 24 + Math.sin(swimPhase * Math.PI * 3) * 2,
						rot: postT < 0.35 ? -postT * 180 : 0,
						swimming: postT >= 0.35
					},
					// Второй и третий зайцы просто заваливаются внутри лодки
					{ x: -fallT * 16, y: fallT * 8, rot: -fallT * 75, swimming: false },
					{ x: -fallT * 14, y: fallT * 8, rot: -fallT * 65, swimming: false }
				];
			}
		} else if (mode === 'shot') {
			actorX = hit ? 185 + postT * 14 : 30 + preT * 155;
			if (hit) {
				boatX = BASE_BOAT_X + postT * 14;
				boatTilt = -Math.sin(Math.min(1, postT * 3) * Math.PI) * 2.5;
			}
		} else {
			actorX = hit ? 185 : 20 + preT * 165;
		}

		return { hit, postT, boatX, boatTilt, actorX, splash, mazayOffset, haresOffset, cfg: configs[mode] };
	});

	function selectMode(newMode) {
		isPlaying = false;
		mode = newMode;
		progress = 0;
	}

	function playExperiment() {
		if (isPlaying) return;
		if (progress >= 0.99) progress = 0;
		isPlaying = true;
		let last = performance.now();
		const duration = mode === 'steamboat' ? 2100 : 1400;

		function tick(now) {
			const dt = now - last;
			last = now;
			progress = Math.min(1, progress + dt / duration);
			if (progress < 1 && isPlaying) requestAnimationFrame(tick);
			else isPlaying = false;
		}
		requestAnimationFrame(tick);
	}
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button class="z-widget-btn" class:active={mode === 'steamboat'} onclick={() => selectMode('steamboat')}>
				🚢 Пароход «Ласточка»
			</button>
			<button class="z-widget-btn" class:active={mode === 'shot'} onclick={() => selectMode('shot')}>
				🔫 Двустволка
			</button>
			<button class="z-widget-btn" class:active={mode === 'photon'} onclick={() => selectMode('photon')}>
				💡 Фотон (свет)
			</button>
		</div>

		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" onclick={playExperiment} disabled={isPlaying}>
				{progress >= 0.99 ? '↻ Повторить (1 000 Дж)' : '▶ Вложить 1 000 Дж'}
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">Кадр:</span>
			<input type="range" min="0" max="1" step="0.01" bind:value={progress} oninput={() => (isPlaying = false)} />
		</label>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 {W} {H}" class="z-widget-svg">
			<defs>
				<linearGradient id="riverGrad" x1="0" y1="0" x2="0" y2="1">
					<stop offset="0%" stop-color="var(--w-accent-cold)" stop-opacity="0.22" />
					<stop offset="100%" stop-color="var(--w-accent-cold)" stop-opacity="0.04" />
				</linearGradient>
			</defs>

			<rect x="0" y={WATER_Y} width={W} height={H - WATER_Y} fill="url(#riverGrad)" />
			<line x1="12" y1={WATER_Y} x2={W - 12} y2={WATER_Y} stroke="var(--w-accent-cold)" stroke-width="1.5" stroke-opacity="0.65" />

			<g transform="translate(18, 16)">
				<rect x="0" y="0" width="355" height="56" rx="6" fill="var(--w-bg-card)" stroke="var(--w-border-control)" />
				<text x="12" y="20" fill="var(--w-text-main)" font-size="12" font-weight="700">{scene.cfg.title} — {scene.cfg.subtitle}</text>
				<text x="12" y="37" fill={scene.cfg.accent} font-size="11" font-weight="700">Импульс p = {scene.cfg.momentum}</text>
				<text x="12" y="50" fill="var(--w-text-muted)" font-size="10.5">Скорость лодки после удара: {scene.cfg.boatSpeed}</text>
			</g>

			{#if mode === 'steamboat'}
				<g transform="translate({scene.actorX}, {WATER_Y})">
					<path d="M -210,-52 L -15,-52 L 15,-22 L 0,14 L -210,14 Z" fill="var(--w-bg-btn)" stroke="var(--w-accent-cold)" stroke-width="2" />
					<rect x="-175" y="-82" width="110" height="30" rx="3" fill="var(--w-border-control)" />
					<rect x="-135" y="-112" width="18" height="30" fill="var(--w-text-dim)" />
					<circle cx="-132" cy="-122" r="6" fill="var(--w-text-dim)" opacity="0.4" />
					<text x="-95" y="-22" fill="var(--w-text-main)" font-size="11" font-weight="700" text-anchor="middle">«ЛАСТОЧКА»</text>
				</g>
			{:else if mode === 'shot'}
				<g transform="translate(26, {WATER_Y - 22})">
					<rect x="-16" y="-4" width="38" height="6" rx="2" fill="var(--w-text-muted)" />
					<path d="M -22,6 L -6,-4 L -4,4 L -18,12 Z" fill="var(--w-accent)" />
				</g>
				{#if !scene.hit}
					<g transform="translate({scene.actorX}, {WATER_Y - 21})">
						<circle cx="0" cy="-3" r="2.2" fill="var(--w-accent)" />
						<circle cx="-7" cy="1" r="2.2" fill="var(--w-accent)" />
						<circle cx="-3" cy="4" r="2.2" fill="var(--w-accent)" />
						<line x1="-14" y1="0" x2="-36" y2="0" stroke="var(--w-accent)" stroke-width="1.2" stroke-dasharray="3 2" />
					</g>
				{/if}
			{:else}
				<g transform="translate(24, {WATER_Y - 22})">
					<rect x="-14" y="-7" width="26" height="14" rx="3" fill="var(--w-border-control)" stroke="var(--w-accent-err)" />
					<polygon points="12,-9 18,-12 18,12 12,9" fill="var(--w-accent-err)" />
				</g>
				{#if !scene.hit}
					<g transform="translate({scene.actorX}, {WATER_Y - 22})">
						<path d="M -36,0 Q -30,-8 -24,0 T -12,0 T 0,0" fill="none" stroke="var(--w-accent-err)" stroke-width="2.5" />
						<polygon points="6,0 -2,-4 -2,4" fill="var(--w-accent-err)" />
					</g>
				{/if}
			{/if}

			<g transform="translate({scene.boatX}, {WATER_Y}) rotate({scene.boatTilt})">
				<rect x="-148" y="-34" width="10" height="36" rx="2" fill="var(--w-accent)" stroke="var(--w-text-main)" stroke-width="1.2" />
				<path d="M -140,-14 L 130,-14 L 154,-22 L 128,12 L -124,12 Z" fill="var(--w-bg-btn)" stroke="var(--w-text-muted)" stroke-width="2" />
				{#if mode === 'shot' && scene.hit}
					<circle cx="-146" cy="-24" r="2.2" fill="var(--w-accent-err)" />
					<circle cx="-146" cy="-16" r="2.2" fill="var(--w-accent-err)" />
				{/if}
				<g transform="translate({-95 + scene.mazayOffset.x}, {-14 + scene.mazayOffset.y}) rotate({scene.mazayOffset.rot})">
					<path d="M -10,0 L -7,-30 L 8,-30 L 11,0 Z" fill="var(--w-border-control)" />
					<circle cx="0" cy="-37" r="7" fill="var(--w-text-body)" />
					<path d="M -8,-40 Q 0,-48 8,-40 Z" fill="var(--w-accent)" />
					<path d="M -4,-34 Q 3,-22 8,-33 Z" fill="var(--w-text-main)" />
				</g>
				{#each [-35, 18, 68] as hx, idx}
					{@const off = scene.haresOffset[idx]}
					<g transform="translate({hx + off.x}, {-18 + off.y}) rotate({off.rot})">
						{#if off.swimming}
							<!-- Плывущий заяц: торчат голова, уши и круги на воде -->
							<ellipse cx="4" cy="4" rx="14" ry="3" fill="none" stroke="var(--w-accent-cold)" stroke-width="1.2" />
							<circle cx="5" cy="-2" r="5" fill="var(--w-accent)" />
							<ellipse cx="3" cy="-10" rx="1.8" ry="6" fill="var(--w-accent)" />
							<ellipse cx="7" cy="-10" rx="1.8" ry="6" fill="var(--w-accent)" />
						{:else}
							<ellipse cx="0" cy="0" rx="9" ry="6" fill="var(--w-accent)" />
							<circle cx="7" cy="-5" r="4.5" fill="var(--w-accent)" />
							<ellipse cx="5" cy="-12" rx="1.8" ry="5.5" fill="var(--w-accent)" />
							<ellipse cx="8" cy="-12" rx="1.8" ry="5.5" fill="var(--w-accent)" />
						{/if}
					</g>
				{/each}
			</g>

			{#if scene.hit && scene.postT < 0.25}
				<circle cx={scene.boatX - 148} cy={WATER_Y - 18} r={14 + scene.postT * 45} fill="none" stroke={scene.cfg.accent} stroke-width="2.5" opacity={1 - scene.postT * 4} />
			{/if}

			{#if scene.splash}
				<g transform="translate({BASE_BOAT_X - 110}, {WATER_Y})" fill="none" stroke="var(--w-accent-cold)" stroke-width="1.6">
					<path d="M -25,0 Q -18,-12 -10,-2 M 12,0 Q 20,-14 28,-2" />
					<text x="0" y="24" fill="var(--w-accent-cold)" stroke="none" font-size="11" font-weight="700" text-anchor="middle">
						Бульк! Один косой освежился, остальные удержались!
					</text>
				</g>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>{scene.cfg.summary}</span>
	</div>
</div>
