<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 256;

	// Геометрия левого графика (осциллограмма импульсов)
	const WAVE_X = 44;
	const WAVE_W = 340;
	const PLOT_Y = 34;
	const PLOT_H = 176;
	const MID_Y = PLOT_Y + PLOT_H * 0.5;
	const AMP_PX = 62;

	// Геометрия правого графика (спектр гармоник)
	const SPEC_X = 414;
	const SPEC_W = 148;
	const SPEC_BASE_Y = PLOT_Y + PLOT_H;
	const SPEC_MAX_H = 152;

	const PRESETS = Array(
		{ count: 1, label: '1 (синус)' },
		{ count: 3, label: '3 гармоники' },
		{ count: 5, label: '5 гармоник' },
		{ count: 12, label: '12 гармоник' },
		{ count: 25, label: '25 гармоник' }
	);

	const HARMONIC_COLORS = Array('#38bdf8', '#22c55e', '#a855f7', '#ec4899', '#eab308');

	let harmonicsCount = $state(3);
	let showComponents = $state(true);

	const toWaveX = (phase) => WAVE_X + (phase / (4 * Math.PI)) * WAVE_W;
	const toWaveY = (val) => MID_Y - val * AMP_PX;

	// Сетка осциллографа
	const yTicksWave = Array(-1, 0, 1);
	const yGridWave = Array();
	for (let i = 0; i < yTicksWave.length; i += 1) {
		yGridWave.push({
			val: yTicksWave[i],
			y: toWaveY(yTicksWave[i])
		});
	}

	const xTicksWave = Array(0, 1, 2, 3, 4);
	const xGridWave = Array();
	for (let i = 0; i < xTicksWave.length; i += 1) {
		xGridWave.push({
			label: xTicksWave[i] === 0 ? '0' : `${xTicksWave[i]}π`,
			x: toWaveX(xTicksWave[i] * Math.PI)
		});
	}

	// Сетка спектра (показываем первые 9 нечётных гармоник: k = 1, 3, 5, 7, 9, 11, 13, 15, 17)
	const SPEC_ORDERS = Array(1, 3, 5, 7, 9, 11, 13, 15, 17);

	const waveData = $derived.by(() => {
		const steps = 260;
		let targetPts = '';
		let sumPts = '';

		// Массив строк точек для первых 5 отдельных гармоник
		const maxVisibleComp = Math.min(harmonicsCount, 5);
		const compArrays = Array();
		for (let idx = 0; idx < maxVisibleComp; idx += 1) {
			compArrays.push('');
		}

		for (let s = 0; s <= steps; s += 1) {
			const phi = (s / steps) * 4 * Math.PI;
			const px = toWaveX(phi);

			// Идеальный прямоугольный меандр (амплитуда +-1)
			const sinBase = Math.sin(phi);
			const targetVal = Math.abs(sinBase) < 1e-6 ? 0 : sinBase > 0 ? 1 : -1;
			targetPts += `${px.toFixed(1)},${toWaveY(targetVal).toFixed(1)} `;

			// Сумма ряда Фурье: (4/pi) * sum_{m=0}^{N-1} sin((2m+1)*phi) / (2m+1)
			let sumVal = 0;
			for (let m = 0; m < harmonicsCount; m += 1) {
				const k = 2 * m + 1;
				const term = (4 / Math.PI) * (Math.sin(k * phi) / k);
				sumVal += term;

				if (m < maxVisibleComp) {
					compArrays[m] += `${px.toFixed(1)},${toWaveY(term).toFixed(1)} `;
				}
			}

			sumPts += `${px.toFixed(1)},${toWaveY(sumVal).toFixed(1)} `;
		}

		const components = Array();
		for (let m = 0; m < maxVisibleComp; m += 1) {
			components.push({
				order: 2 * m + 1,
				color: HARMONIC_COLORS[m % HARMONIC_COLORS.length],
				pts: compArrays[m].trim()
			});
		}

		// Столбцы спектра для 1..17 гармоник
		const specBars = Array();
		const slotW = SPEC_W / SPEC_ORDERS.length;
		const barW = slotW - 5;
		const maxKIncluded = 2 * harmonicsCount - 1;

		for (let i = 0; i < SPEC_ORDERS.length; i += 1) {
			const k = SPEC_ORDERS[i];
			const ampNorm = 1 / k; // относительная высота (1, 1/3, 1/5...)
			const bh = ampNorm * SPEC_MAX_H;
			const bx = SPEC_X + i * slotW + 2.5;
			const by = SPEC_BASE_Y - bh;
			const active = k <= maxKIncluded;

			specBars.push({
				k,
				bx,
				by,
				bw: barW,
				bh,
				active
			});
		}

		return {
			targetPts: targetPts.trim(),
			sumPts: sumPts.trim(),
			components,
			specBars,
			maxK: maxKIncluded
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Гармоник: <b>{harmonicsCount}</b> (до {waveData.maxK}f)</span>
			<input type="range" min="1" max="25" step="1" bind:value={harmonicsCount} />
		</div>

		<div class="z-widget-group">
			{#each PRESETS as p}
				<button
					type="button"
					class="z-widget-btn"
					class:active={harmonicsCount === p.count}
					onclick={() => (harmonicsCount = p.count)}
				>
					{p.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check cold">
				<input type="checkbox" bind:checked={showComponents} />
				Отдельные синусоиды
			</label>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Разложение прямоугольного сигнала мультивибратора в ряд Фурье"
		>
			<!-- ЛЕВАЯ ПАНЕЛЬ: СБОРКА ИМПУЛЬСА ИЗ СИНУСОИД -->
			<text
				x={WAVE_X + WAVE_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Сигнал мультивибратора (сумма {harmonicsCount} нечётных гармоник)
			</text>

			<rect
				x={WAVE_X}
				y={PLOT_Y}
				width={WAVE_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Горизонтальная сетка -->
			{#each yGridWave as yg}
				<line
					x1={WAVE_X}
					y1={yg.y}
					x2={WAVE_X + WAVE_W}
					y2={yg.y}
					stroke={yg.val === 0 ? 'var(--w-text-dim)' : 'var(--w-border-subtle)'}
					stroke-width="1"
					stroke-dasharray={yg.val === 0 ? '3,3' : 'none'}
				/>
				<text
					x={WAVE_X - 6}
					y={yg.y + 3}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="8"
				>
					{yg.val > 0 ? '+U' : yg.val < 0 ? '−U' : '0'}
				</text>
			{/each}

			<!-- Вертикальная сетка -->
			{#each xGridWave as xg}
				<line
					x1={xg.x}
					y1={PLOT_Y}
					x2={xg.x}
					y2={PLOT_Y + PLOT_H}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={xg.x}
					y={PLOT_Y + PLOT_H + 13}
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="8"
				>
					{xg.label}
				</text>
			{/each}

			<!-- Эталонный прямоугольный меандр (пунктир) -->
			<polyline
				points={waveData.targetPts}
				fill="none"
				stroke="var(--w-text-dim)"
				stroke-width="1.3"
				stroke-dasharray="4,3"
			/>

			<!-- Отдельные синусоиды (первые 5 гармоник) -->
			{#if showComponents}
				{#each waveData.components as comp}
					<polyline
						points={comp.pts}
						fill="none"
						stroke={comp.color}
						stroke-width="1.2"
						stroke-opacity="0.7"
					/>
				{/each}
			{/if}

			<!-- Итоговая сумма ряда Фурье -->
			<polyline
				points={waveData.sumPts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.5"
				stroke-linejoin="round"
			/>

			<text
				x={WAVE_X + WAVE_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Пунктир: идеальный меандр | Янтарная линия: сумма синусоид f + 3f + 5f...
			</text>

			<!-- ПРАВАЯ ПАНЕЛЬ: СПЕКТР АМПЛИТУД (РЕЦЕПТ ФУРЬЕ) -->
			<text
				x={SPEC_X + SPEC_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Спектр (вклад гармоник)
			</text>

			<rect
				x={SPEC_X}
				y={PLOT_Y}
				width={SPEC_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each waveData.specBars as bar}
				<rect
					x={bar.bx}
					y={bar.by}
					width={bar.bw}
					height={bar.bh}
					fill={bar.active ? 'var(--w-accent)' : 'var(--w-text-dim)'}
					fill-opacity={bar.active ? '0.85' : '0.2'}
					stroke={bar.active ? 'var(--w-accent)' : 'var(--w-border-control)'}
					stroke-width="0.8"
				/>
				<text
					x={bar.bx + bar.bw * 0.5}
					y={PLOT_Y + PLOT_H + 13}
					text-anchor="middle"
					fill={bar.active ? 'var(--w-text-main)' : 'var(--w-text-dim)'}
					font-size="7.4"
				>
					{bar.k}f
				</text>
			{/each}

			<text
				x={SPEC_X + SPEC_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Амплитуды: 1, 1/3, 1/5, 1/7...
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Рецепт прямоугольного импульса:</b> чтобы собрать рубленый сигнал мультивибратора, нужны только нечётные гармоники (<b>1f, 3f, 5f, 7f...</b>) с убывающей амплитудой <b>1/k</b>. При <b>1 гармонике</b> виден плавный синус; уже при <b>3–5 гармониках</b> вершина уплощается, а фронты становятся крутыми. Обратите внимание на острые «ушки» у самых углов при большом числе гармоник — это знаменитое <b>явление Гиббса</b> (небольшой всплеск на резком разрыве, который не исчезает полностью).
		</div>
	</div>
</div>
