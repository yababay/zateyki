<script>
	import '#lib/styles/widget.scss';

	let mach = $state(1.6); // 0.4 .. 2.5
	let playing = $state(true);
	let tick = $state(0);

	// Скорость звука на холсте (пикселей за шаг)
	const soundSpeed = 2.4;
	const emitInterval = 11; // каждые N тиков пуля испускает новую волну-«новость»

	const statusInfo = $derived.by(() => {
		if (mach < 0.96) {
			return {
				badge: 'Дозвук (M < 1)',
				color: '#38bdf8',
				title: 'Новости бегут впереди пули',
				text: 'Звуковые волны обгоняют летящее тело. Молекулы воздуха впереди заранее получают сигнал о приближении преграды и успевают спокойно расступиться.'
			};
		}
		if (mach <= 1.04) {
			return {
				badge: 'Звуковой барьер (M ≈ 1)',
				color: '#f59e0b',
				title: 'Пуля летит ноздря в ноздрю со своим звуком',
				text: 'Все испущенные волны накладываются друг на друга прямо перед носиком пули, образуя плотную стену сжатого воздуха.'
			};
		}
		const halfAngle = ((Math.asin(1 / mach) * 180) / Math.PI).toFixed(1);
		return {
			badge: `Сверхзвук (M = ${mach.toFixed(1)})`,
			color: '#ef4444',
			title: `Конус Маха (полуугол α = ${halfAngle}°)`,
			text: 'Тело обгоняет собственные «новости». Позади носика раздувающиеся звуковые круги складываются в острый ударный конус — за его пределами воздух вообще не подозревает, что пуля уже пролетела.'
		};
	});

	// Позиция носика пули циклически проходит холст слева направо
	const travelSpan = 640;
	const bulletSpeed = $derived(mach * soundSpeed);
	const bulletX = $derived(60 + ((tick * bulletSpeed) % travelSpan));
	const bulletY = 135;

	// Набор круговых волн, испущенных в недавние моменты времени
	const waves = $derived.by(() => {
		const list = [];
		const maxWaves = 16;
		const currentStep = Math.floor(tick / emitInterval);

		for (let i = 0; i < maxWaves; i++) {
			const emitTick = (currentStep - i) * emitInterval;
			const age = tick - emitTick;
			if (age < 0) continue;

			const r = age * soundSpeed;
			if (r > 320) continue;

			// Координата центра волны в момент её рождения (с учётом циклического возврата)
			const rawX = 60 + ((emitTick * bulletSpeed) % travelSpan);
			const centerX = rawX < 60 ? rawX + travelSpan : rawX;

			// Не рисуем волны, оставшиеся от прошлого пролёта через правый край
			if (centerX > bulletX + 5) continue;

			const opacity = Math.max(0.08, 0.55 * (1 - r / 320));
			list.push({ cx: centerX, cy: bulletY, r, opacity });
		}
		return list;
	});

	// Координаты образующих конуса Маха (касательных к кругам при M > 1)
	const coneLines = $derived.by(() => {
		if (mach <= 1.02) return null;
		const sinAlpha = 1 / mach;
		const alpha = Math.asin(sinAlpha);
		const len = 360;
		const dx = Math.cos(alpha) * len;
		const dy = Math.sin(alpha) * len;
		return {
			x1: bulletX,
			y1: bulletY,
			topX: bulletX - dx,
			topY: bulletY - dy,
			botX: bulletX - dx,
			botY: bulletY + dy
		};
	});

	const presets = [
		{ label: 'Дозвук (0.6 М)', val: 0.6 },
		{ label: 'Барьер (1.0 М)', val: 1.0 },
		{ label: 'Пуля (1.6 М)', val: 1.6 },
		{ label: 'Сопло (2.4 М)', val: 2.4 }
	];

	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			tick += 1;
		}, 35);
		return () => clearInterval(timer);
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn play-btn"
				onclick={() => (playing = !playing)}
			>
				{playing ? '⏸ Пауза' : '▶ Пуск'}
			</button>
		</div>

		<div class="z-widget-group">
			{#each presets as p}
				<button
					type="button"
					class="z-widget-btn"
					class:active={Math.abs(mach - p.val) < 0.05 && p.val <= 1.0}
					class:active-err={Math.abs(mach - p.val) < 0.05 && p.val > 1.0}
					onclick={() => {
						mach = p.val;
					}}
				>
					{p.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Число Маха:</span>
			<input
				type="range"
				min="0.4"
				max="2.5"
				step="0.1"
				bind:value={mach}
				aria-label="Число Маха"
			/>
			<span class="z-widget-val">{mach.toFixed(1)} M</span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 270"
			aria-label="Схема образования конуса Маха при дозвуковом и сверхзвуковом движении"
		>
			<!-- Сетка-ориентир -->
			<line
				x1="20"
				y1={bulletY}
				x2="560"
				y2={bulletY}
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="4 4"
			/>

			<!-- Заливка внутренней области конуса Маха (зона, куда уже дошли «новости») -->
			{#if coneLines}
				<polygon
					points="{coneLines.x1},{coneLines.y1} {coneLines.topX},{coneLines.topY} {coneLines.botX},{coneLines.botY}"
					fill="rgba(239, 68, 68, 0.08)"
				/>
			{/if}

			<!-- Расходящиеся звуковые круги (отдельные «новости», испущенные пулей) -->
			{#each waves as w}
				<circle
					cx={w.cx}
					cy={w.cy}
					r={w.r}
					fill="none"
					stroke={statusInfo.color}
					stroke-width="1.3"
					opacity={w.opacity}
				/>
			{/each}

			<!-- Линии ударной волны (образующие конуса Маха) -->
			{#if coneLines}
				<line
					x1={coneLines.x1}
					y1={coneLines.y1}
					x2={coneLines.topX}
					y2={coneLines.topY}
					stroke="#ef4444"
					stroke-width="2.4"
				/>
				<line
					x1={coneLines.x1}
					y1={coneLines.y1}
					x2={coneLines.botX}
					y2={coneLines.botY}
					stroke="#ef4444"
					stroke-width="2.4"
				/>

				<!-- Подпись ударного фронта -->
				<text
					x={Math.max(95, bulletX - 105)}
					y={bulletY - 58}
					fill="#ef4444"
					font-size="8.6"
					font-weight="700"
				>
					Ударный фронт (конус Маха)
				</text>
			{/if}

			<!-- Звуковая стена на барьере M = 1 -->
			{#if mach >= 0.96 && mach <= 1.04}
				<line
					x1={bulletX}
					y1="45"
					x2={bulletX}
					y2="225"
					stroke="#f59e0b"
					stroke-width="2.6"
				/>
				<text
					x={Math.min(470, bulletX + 8)}
					y="60"
					fill="#f59e0b"
					font-size="8.6"
					font-weight="700"
				>
					Звуковой барьер
				</text>
			{/if}

			<!-- Силуэт пули / снаряда -->
			<g transform="translate({bulletX}, {bulletY})">
				<path
					d="M 0 0 C -6 -5, -14 -6, -24 -6 L -28 -6 L -28 6 L -24 6 C -14 6, -6 5, 0 0 Z"
					fill="var(--w-text-main)"
					stroke={statusInfo.color}
					stroke-width="1.4"
				/>
			</g>

			<!-- Плашка-индикатор в углу холста -->
			<g transform="translate(14, 14)">
				<rect
					x="0"
					y="0"
					width="148"
					height="22"
					rx="5"
					fill="var(--w-bg-card)"
					stroke={statusInfo.color}
					stroke-width="1"
				/>
				<text
					x="74"
					y="14"
					text-anchor="middle"
					fill={statusInfo.color}
					font-size="8.8"
					font-weight="700"
				>
					{statusInfo.badge}
				</text>
			</g>

			<!-- Подсказка о зоне тишины перед пулей -->
			{#if mach > 1.05 && bulletX < 460}
				<text
					x={Math.min(515, bulletX + 48)}
					y={bulletY - 12}
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="8.2"
				>
					Тишина: воздух ещё не знает →
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{statusInfo.title}.</b> {statusInfo.text}
		</div>
	</div>
</div>
