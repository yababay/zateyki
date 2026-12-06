<script>
	import '#lib/styles/widget.scss';

	let frame = $state('lab'); // 'lab' | 'electron'
	let beta = $state(0.06);
	let isPlaying = $state(true);
	let time = $state(0);

	let gamma = $derived(1 / Math.sqrt(1 - beta * beta));

	const BASE_STEP = 90;
	const CENTER_X = 320;
	const C_SPEED = 180;

	const protonIds = Array.of(1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25);
	const electronIds = Array.of(2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22);

	let vPx = $derived(beta * C_SPEED);
	let protonStep = $derived(frame === 'lab' ? BASE_STEP : BASE_STEP / gamma);
	let electronStep = $derived(frame === 'lab' ? BASE_STEP : BASE_STEP * gamma);

	// Полная дистанция, которую проплывает лента до плавного зацикливания (6 шагов: от № 14 до № 2)
	const LOOP_STEPS = 6;
	let loopDistance = $derived(LOOP_STEPS * BASE_STEP);

	let protons = $derived.by(() => {
		const rawShift = frame === 'lab' ? 0 : -vPx * time;
		const shift = frame === 'lab' ? 0 : rawShift % (LOOP_STEPS * protonStep);
		return protonIds.map((id, idx) => ({
			id,
			x: CENTER_X + (idx - 6.0) * protonStep + shift
		}));
	});

	let electrons = $derived.by(() => {
		const rawShift = frame === 'lab' ? vPx * time : 0;
		const shift = frame === 'lab' ? rawShift % loopDistance : 0;
		const anchorX = CENTER_X - BASE_STEP / 2;
		return electronIds.map((id) => ({
			id,
			x: anchorX + ((id - 14) / 2) * electronStep + shift,
			isObserver: id === 14,
			isTarget: id === 12
		}));
	});

	let radarState = $derived.by(() => {
		const L = BASE_STEP;
		const t0 = (2 * L) / C_SPEED;

		if (frame === 'lab') {
			const t1 = L / (C_SPEED + vPx);
			const t2 = L / (C_SPEED - vPx);
			const totalT = t1 + t2;
			const cycleTime = time % totalT;

			const shift = (vPx * time) % loopDistance;
			const el14X = CENTER_X - BASE_STEP / 2 + shift;
			const el12X = el14X - electronStep;

			const photonX =
				cycleTime <= t1
					? el14X - vPx * cycleTime - C_SPEED * cycleTime
					: el12X - vPx * (cycleTime - t1) + C_SPEED * (cycleTime - t1);

			return {
				photonX,
				el14X,
				el12X,
				roundTripRatio: (totalT / t0).toFixed(2)
			};
		} else {
			const L_prime = L * gamma;
			const t1 = L_prime / C_SPEED;
			const totalT = 2 * t1;
			const cycleTime = time % totalT;

			const el14X = CENTER_X - BASE_STEP / 2;
			const el12X = el14X - electronStep;

			const photonX =
				cycleTime <= t1
					? el14X - (cycleTime / t1) * electronStep
					: el12X + ((cycleTime - t1) / t1) * electronStep;

			return {
				photonX,
				el14X,
				el12X,
				roundTripRatio: (totalT / t0).toFixed(2)
			};
		}
	});

	$effect(() => {
		if (!isPlaying) return;
		let rafId;
		let lastTs = performance.now();

		const tick = (now) => {
			time += (now - lastTs) / 1000;
			lastTs = now;
			rafId = requestAnimationFrame(tick);
		};

		rafId = requestAnimationFrame(tick);
		return () => cancelAnimationFrame(rafId);
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Наблюдатель:</span>
			<button
				class="z-widget-btn"
				class:active={frame === 'lab'}
				onclick={() => (frame = 'lab')}
			>
				Земля
			</button>
			<button
				class="z-widget-btn"
				class:active={frame === 'electron'}
				onclick={() => (frame = 'electron')}
			>
				Электрон № 14
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">v = {(beta * 100).toFixed(0)}% c (γ={gamma.toFixed(2)})</span>
			<input type="range" min="0" max="0.82" step="0.02" bind:value={beta} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" onclick={() => (isPlaying = !isPlaying)}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
			<button class="z-widget-btn" onclick={() => (time = 0)}>Сброс</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 230" class="z-widget-svg">
			<line x1="16" y1="68" x2="624" y2="68" stroke="var(--w-border)" stroke-dasharray="4 4" />
			<line x1="16" y1="150" x2="624" y2="150" stroke="var(--w-border)" stroke-dasharray="4 4" />

			<text x="20" y="38" fill="var(--w-accent)" font-size="12">
				Ионы решётки (+) {frame === 'lab' ? '— покоятся' : '— летят влево (сжаты в γ раз)'}
			</text>
			<text x="20" y="202" fill="var(--w-accent-cold)" font-size="12">
				Электроны тока (−) {frame === 'lab' ? '— бегут вправо' : '— покоятся (растянуты в γ раз)'}
			</text>

			<!-- Протоны (тёплый янтарь) -->
			{#each protons as p (p.id)}
				<g transform="translate({p.x}, 68)">
					<circle r="15" fill="var(--w-bg-card)" stroke="var(--w-accent)" stroke-width="2" />
					<text y="4" fill="var(--w-accent)" font-size="11" font-weight="700" text-anchor="middle">
						{p.id}
					</text>
				</g>
			{/each}

			<!-- Электроны (холодный синий/голубой) -->
			{#each electrons as el (el.id)}
				<g transform="translate({el.x}, 150)">
					{#if el.isObserver}
						<circle r="22" fill="none" stroke="var(--w-accent-cold)" stroke-width="1.5" stroke-dasharray="3 3" />
					{/if}
					<circle
						r="15"
						fill={el.isObserver ? 'var(--w-accent-cold)' : 'var(--w-bg-card)'}
						stroke="var(--w-accent-cold)"
						stroke-width={el.isTarget ? '2.5' : '2'}
					/>
					<text
						y="4"
						fill={el.isObserver ? 'var(--w-bg-stage)' : 'var(--w-accent-cold)'}
						font-size="11"
						font-weight="700"
						text-anchor="middle"
					>
						{el.id}
					</text>
				</g>
			{/each}

			<!-- Измерительный луч и фотон -->
			<line
				x1={radarState.el12X}
				y1="112"
				x2={radarState.el14X}
				y2="112"
				stroke="var(--w-text-dim)"
				stroke-dasharray="3 3"
			/>
			<text
				x={(radarState.el12X + radarState.el14X) / 2}
				y="104"
				fill="var(--w-text-muted)"
				font-size="11"
				text-anchor="middle"
			>
				L = {frame === 'lab' ? '1.00 L₀' : `${gamma.toFixed(2)} L₀`}
			</text>

			<g transform="translate({radarState.photonX}, 112)">
				<circle r="7" fill="var(--w-text-main)" opacity="0.25" />
				<circle r="3.5" fill="var(--w-text-main)" />
			</g>
		</svg>
	</div>

	<div class="z-widget-footer mono">
		<span>Цикл света (№ 14 ↔ № 12): <b>{radarState.roundTripRatio} × t₀</b></span>
		<span>
			{frame === 'lab'
				? 'Обратно свету приходится догонять убегающий № 14.'
				: 'По часам № 14 свет идёт дольше — значит, сосед № 12 дальше.'}
		</span>
	</div>
</div>

<style lang="scss">
	input[type='range'] {
		accent-color: var(--w-accent);
		width: 110px;
		cursor: pointer;
	}
</style>
