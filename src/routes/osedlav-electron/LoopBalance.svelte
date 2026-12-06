<script>
	import '#lib/styles/widget.scss';

	let frame = $state('lab'); // 'lab' | 'electron'
	let beta = $state(0.45);
	let isPlaying = $state(true);
	let showProbe = $state(false);
	let time = $state(0);

	let gamma = $derived(1 / Math.sqrt(1 - beta * beta));

	// Геометрия полупетли
	const X_LEFT = 120;
	const X_RIGHT = 570;
	const Y_TOP = 54;
	const Y_BOT = 156;
	const BASE_STEP = 56;
	const C_SPEED = 140;

	let vPx = $derived(beta * C_SPEED);

	// Релятивистская скорость встречных электронов в верхней ветви: 2v / (1 + v^2/c^2)
	let betaTopRel = $derived((2 * beta) / (1 + beta * beta));
	let vTopRelPx = $derived(betaTopRel * C_SPEED);

	// Шаги между частицами
	let protonStep = $derived(frame === 'lab' ? BASE_STEP : BASE_STEP / gamma);
	let botElStep = $derived(frame === 'lab' ? BASE_STEP : BASE_STEP * gamma);
	let topElStep = $derived(
		frame === 'lab' ? BASE_STEP : BASE_STEP / (gamma * (1 + beta * beta))
	);

	function buildTrackParticles(step, shift, y, prefix) {
		const minX = X_LEFT + 16;
		const maxX = X_RIGHT - 16;
		const count = Math.ceil((maxX - minX) / step) + 3;
		const startX = minX - step + (((shift % step) + step) % step);

		return Array.from({ length: count }, (_, i) => ({
			key: `${prefix}-${i}`,
			x: startX + i * step,
			y
		})).filter((p) => p.x >= minX && p.x <= maxX);
	}

	let topProtons = $derived(
		buildTrackParticles(protonStep, frame === 'lab' ? 0 : -vPx * time, Y_TOP, 'tp')
	);
	let botProtons = $derived(
		buildTrackParticles(protonStep, frame === 'lab' ? 0 : -vPx * time, Y_BOT, 'bp')
	);

	let topElectrons = $derived(
		buildTrackParticles(
			topElStep,
			frame === 'lab' ? -vPx * time : -vTopRelPx * time,
			Y_TOP + 20,
			'te'
		)
	);

	// Позиция X опорного электрона в нижней ветви
	let observerX = $derived.by(() => {
		const minX = X_LEFT + 16;
		const maxX = X_RIGHT - 16;
		if (frame === 'electron') return 340;
		const span = maxX - minX;
		return minX + ((((vPx * time) % span) + span) % span);
	});

	let botElectrons = $derived.by(() => {
		const minX = X_LEFT + 16;
		const maxX = X_RIGHT - 16;

		if (frame === 'electron') {
			const leftCount = Math.ceil((observerX - minX) / botElStep) + 1;
			const rightCount = Math.ceil((maxX - observerX) / botElStep) + 1;
			const total = leftCount + rightCount + 1;
			return Array.from({ length: total }, (_, i) => {
				const offset = i - leftCount;
				return {
					key: `be-static-${offset}`,
					x: observerX + offset * botElStep,
					y: Y_BOT - 20,
					isObserver: offset === 0
				};
			}).filter((p) => p.x >= minX && p.x <= maxX);
		} else {
			const shift = vPx * time;
			const count = Math.ceil((maxX - minX) / botElStep) + 3;
			const startX = minX - botElStep + (((shift % botElStep) + botElStep) % botElStep);
			return Array.from({ length: count }, (_, i) => ({
				key: `be-lab-${i}`,
				x: startX + i * botElStep,
				y: Y_BOT - 20,
				isObserver: false
			})).filter((p) => p.x >= minX && p.x <= maxX);
		}
	});

	let chargeShiftPercent = $derived((gamma * beta * beta * 100).toFixed(0));

	// Длины векторов сил для внешнего электрона
	let forceVectors = $derived.by(() => {
		const strength = Math.min(1, beta / 0.75);
		const fNear = 44 * strength;
		const fFar = 16 * strength;
		const fNet = fNear - fFar;
		return { fNear, fFar, fNet };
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
				Электрон внизу
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">v = {(beta * 100).toFixed(0)}% c</span>
			<input type="range" min="0" max="0.75" step="0.03" bind:value={beta} />
		</label>

		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={showProbe}
				onclick={() => (showProbe = !showProbe)}
			>
				Внешний электрон
			</button>
			<button class="z-widget-btn play-btn" onclick={() => (isPlaying = !isPlaying)}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 {showProbe ? 295 : 225}" class="z-widget-svg">
			<defs>
				<marker id="arr-attract" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="6" markerHeight="6" orient="auto">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-accent)" />
				</marker>
				<marker id="arr-repel" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="6" markerHeight="6" orient="auto">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-accent-cold)" />
				</marker>
				<marker id="arr-net" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="6" markerHeight="6" orient="auto">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-text-main)" />
				</marker>
			</defs>

			<!-- Контур полупетли -->
			<path
				d="M {X_LEFT} {Y_TOP + 10} L {X_RIGHT} {Y_TOP + 10} L {X_RIGHT} {Y_BOT - 10} L {X_LEFT} {Y_BOT - 10}"
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="32"
				stroke-linejoin="round"
				opacity="0.35"
			/>
			<path
				d="M {X_LEFT} {Y_TOP + 10} L {X_RIGHT} {Y_TOP + 10} L {X_RIGHT} {Y_BOT - 10} L {X_LEFT} {Y_BOT - 10}"
				fill="none"
				stroke="var(--w-border)"
				stroke-width="1.5"
				stroke-linejoin="round"
			/>

			<!-- Батарейка -->
			<rect
				x="42"
				y="38"
				width="78"
				height="134"
				rx="8"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
				stroke-width="1.5"
			/>
			<text x="81" y="68" fill="var(--w-accent)" font-size="16" font-weight="700" text-anchor="middle">+</text>
			<text x="81" y="110" fill="var(--w-text-dim)" font-size="11" text-anchor="middle">Батарея</text>
			<text x="81" y="158" fill="var(--w-accent-cold)" font-size="18" font-weight="700" text-anchor="middle">−</text>

			<!-- Подписи ветвей -->
			<text
				x="345"
				y="28"
				fill={frame === 'lab' || beta === 0 ? 'var(--w-text-muted)' : 'var(--w-accent-cold)'}
				font-size="12"
				font-weight="600"
				text-anchor="middle"
			>
				{frame === 'lab' || beta === 0
					? 'Верхняя ветвь: нейтральна (0)'
					: `Верхняя ветвь: избыток «−» (−${chargeShiftPercent}%)`}
			</text>

			<text
				x="345"
				y="194"
				fill={frame === 'lab' || beta === 0 ? 'var(--w-text-muted)' : 'var(--w-accent)'}
				font-size="12"
				font-weight="600"
				text-anchor="middle"
			>
				{frame === 'lab' || beta === 0
					? 'Нижняя ветвь: нейтральна (0)'
					: `Нижняя ветвь: избыток «+» (+${chargeShiftPercent}%)`}
			</text>

			<!-- Частицы верхней ветви -->
			{#each topProtons as p (p.key)}
				<circle cx={p.x} cy={p.y} r="5.5" fill="var(--w-accent)" />
			{/each}
			{#each topElectrons as el (el.key)}
				<circle cx={el.x} cy={el.y} r="5.5" fill="var(--w-accent-cold)" />
			{/each}

			<!-- Частицы нижней ветви -->
			{#each botProtons as p (p.key)}
				<circle cx={p.x} cy={p.y} r="5.5" fill="var(--w-accent)" />
			{/each}
			{#each botElectrons as el (el.key)}
				{#if el.isObserver}
					<circle cx={el.x} cy={el.y} r="10" fill="none" stroke="var(--w-text-main)" stroke-width="1.5" stroke-dasharray="2 2" />
				{/if}
				<circle
					cx={el.x}
					cy={el.y}
					r={el.isObserver ? '6.5' : '5.5'}
					fill={el.isObserver ? 'var(--w-text-main)' : 'var(--w-accent-cold)'}
				/>
			{/each}

			<!-- Внешний пробный электрон и векторы сил -->
			{#if showProbe}
				{@const probeY = 242}
				<g transform="translate({observerX}, {probeY})">
					<circle r="7.5" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2.5" />
					<text y="3.5" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="middle">−</text>

					{#if beta > 0}
						{#if frame === 'electron'}
							<!-- 1. Сильное притяжение к ближней (+) ветви (вверх) -->
							<line
								x1="-8"
								y1="-10"
								x2="-8"
								y2={-10 - forceVectors.fNear}
								stroke="var(--w-accent)"
								stroke-width="2.2"
								marker-end="url(#arr-attract)"
							/>
							<text x="-14" y={-12 - forceVectors.fNear / 2} fill="var(--w-accent)" font-size="10.5" text-anchor="end">
								Притяжение (+)
							</text>

							<!-- 2. Слабое отталкивание от дальней (−) ветви (вниз) -->
							<line
								x1="-8"
								y1="10"
								x2="-8"
								y2={10 + forceVectors.fFar}
								stroke="var(--w-accent-cold)"
								stroke-width="2"
								marker-end="url(#arr-repel)"
							/>
							<text x="-14" y={14 + forceVectors.fFar} fill="var(--w-accent-cold)" font-size="10.5" text-anchor="end">
								Отталкивание (−)
							</text>

							<!-- 3. Итоговая (результирующая) электрическая сила вверх -->
							<line
								x1="10"
								y1="-10"
								x2="10"
								y2={-10 - forceVectors.fNet}
								stroke="var(--w-text-main)"
								stroke-width="2.5"
								marker-end="url(#arr-net)"
							/>
							<text x="16" y={-12 - forceVectors.fNet / 2} fill="var(--w-text-main)" font-size="11" font-weight="700">
								Итоговая сила Эйнштейна
							</text>
						{:else}
							<!-- На Земле: магнитная сила Лоренца вверх -->
							<line
								x1="0"
								y1="-10"
								x2="0"
								y2={-10 - forceVectors.fNet}
								stroke="var(--w-text-main)"
								stroke-width="2.5"
								marker-end="url(#arr-net)"
							/>
							<text x="10" y={-12 - forceVectors.fNet / 2} fill="var(--w-text-main)" font-size="11" font-weight="700">
								Магнитная сила Лоренца
							</text>
						{/if}
					{/if}
				</g>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if frame === 'lab' || beta === 0}
				На Земле провод нейтрален: на летящий внешний электрон действует только <b>магнитная сила Лоренца</b>.
			{:else}
				В системе электрона ближняя ветвь (+) тянет сильнее, чем отталкивает дальняя (−): итог — та же сила вверх, но <b>чисто электрическая</b>.
			{/if}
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
