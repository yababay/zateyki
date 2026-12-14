<script>
	import '#lib/styles/widget.scss';

	let nozzleType = $state('laval'); // 'convergent' | 'laval'
	let chamberPressure = $state(80); // 40 .. 100 (условные атм)
	let playing = $state(true);
	let tick = $state(0);

	// Геометрия сопла по оси X (от x = 60 до x = 520, горловина на x = 230)
	function getHalfHeight(x, type) {
		if (x <= 230) {
			// Сужающаяся часть (конфузор): от 66px до 22px
			const t = (x - 60) / (230 - 60);
			const smooth = 0.5 - 0.5 * Math.cos(t * Math.PI);
			return 66 - smooth * 44;
		}
		if (type === 'convergent') {
			// Обычное сужающееся сопло обрывается/остаётся узким
			return 22;
		}
		// Расширяющийся раструб Лаваля (диффузор): от 22px до 62px
		const t = (x - 230) / (520 - 230);
		const smooth = 0.5 - 0.5 * Math.cos(t * Math.PI);
		return 22 + smooth * 40;
	}

	// Вычисляем число Маха, нормированную температуру (0..1) и давление (0..1) в точке x
	function getFlowParams(x, type, pIn) {
		const pFactor = 0.75 + (pIn / 100) * 0.35; // влияет на степень расширения
		if (x <= 230) {
			const t = (x - 60) / (230 - 60);
			const mach = 0.22 + Math.pow(t, 1.35) * 0.78; // ровно 1.00 в горловине
			const temp = 1.0 - Math.pow(t, 1.3) * 0.22;
			const press = 1.0 - Math.pow(t, 1.3) * 0.47;
			return { mach, temp, press };
		}
		if (type === 'convergent') {
			// Запирание потока: быстрее M = 1 в сужающемся сопле газ не разгоняется
			return { mach: 1.0, temp: 0.78, press: 0.53 };
		}
		const t = (x - 230) / (520 - 230);
		const maxMach = 1.0 + 1.85 * pFactor;
		const mach = 1.0 + Math.pow(t, 0.85) * (maxMach - 1.0);
		const temp = Math.max(0.16, 0.78 - Math.pow(t, 0.85) * 0.56 * pFactor);
		const press = Math.max(0.04, 0.53 - Math.pow(t, 0.75) * 0.47 * pFactor);
		return { mach, temp, press };
	}

	// Контур стенок сопла для SVG
	const nozzlePaths = $derived.by(() => {
		const topPts = [];
		const botPts = [];
		const cy = 112;
		const endX = nozzleType === 'convergent' ? 275 : 520;

		for (let x = 60; x <= endX; x += 10) {
			const h = getHalfHeight(x, nozzleType);
			topPts.push(`${x},${(cy - h).toFixed(1)}`);
			botPts.unshift(`${x},${(cy + h).toFixed(1)}`);
		}
		return {
			endX,
			cy,
			polygon: [...topPts, ...botPts].join(' '),
			topLine: topPts.join(' '),
			botLine: [...botPts].reverse().join(' ')
		};
	});

	// Графики M(x), T(x), P(x) в нижней части виджета (y от 195 до 265)
	const chartPaths = $derived.by(() => {
		const mPts = [];
		const tPts = [];
		const pPts = [];
		const endX = nozzleType === 'convergent' ? 275 : 520;

		for (let x = 60; x <= endX; x += 8) {
			const { mach, temp, press } = getFlowParams(x, nozzleType, chamberPressure);
			// Шкала: y = 262 (низ) .. 196 (верх)
			const yMach = 262 - Math.min(1, mach / 3.2) * 66;
			const yTemp = 262 - temp * 66;
			const yPress = 262 - press * 66;
			mPts.push(`${x},${yMach.toFixed(1)}`);
			tPts.push(`${x},${yTemp.toFixed(1)}`);
			pPts.push(`${x},${yPress.toFixed(1)}`);
		}
		return {
			mach: mPts.join(' '),
			temp: tPts.join(' '),
			press: pPts.join(' ')
		};
	});

	// Анимированные молекулы газа, летящие через сопло
	const particleSeeds = Array.from({ length: 34 }, (_, i) => ({
		id: i,
		phase: (i * 0.0294) % 1,
		lane: ((i * 7) % 11) / 5 - 1 // от -1 до +1 по высоте канала
	}));

	const particles = $derived.by(() => {
		const cy = 112;
		return particleSeeds.map((p) => {
			// Нелинейное продвижение вдоль X (в раструбе молекулы летят быстрее!)
			const u = (p.phase + tick * 0.0085) % 1;
			const x =
				nozzleType === 'convergent'
					? 65 + u * 440
					: 65 + Math.pow(u, 0.82) * 450;

			const clampedX = Math.min(520, x);
			const { mach, temp } = getFlowParams(clampedX, nozzleType, chamberPressure);

			// Половина высоты струи (после выхода из короткого сопла струя слегка расплывается)
			const h =
				nozzleType === 'convergent' && x > 275
					? 22 + (x - 275) * 0.14
					: getHalfHeight(clampedX, nozzleType) - 5;

			// Тепловая «дрожь» молекул: сильная в горячем котле, почти нулевая в холодном сверхзвуке
			const jitterAmp = temp * 4.5;
			const jitterY = Math.sin(tick * 0.45 + p.id * 2.1) * jitterAmp;
			const y = cy + p.lane * h * 0.82 + jitterY;

			// Цвет от горячего оранжево-красного (temp ≈ 1) до холодного голубого (temp ≈ 0.2)
			const r = Math.round(56 + temp * 195);
			const g = Math.round(189 - temp * 95);
			const b = Math.round(248 - temp * 185);

			return {
				x,
				y,
				mach,
				color: `rgb(${r}, ${g}, ${b})`
			};
		});
	});

	const exitStats = $derived.by(() => {
		const endX = nozzleType === 'convergent' ? 275 : 520;
		const { mach, temp } = getFlowParams(endX, nozzleType, chamberPressure);
		const tempKelvin = Math.round(300 + temp * 2100);
		return {
			mach: mach.toFixed(2),
			tempKelvin
		};
	});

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
			<button
				type="button"
				class="z-widget-btn"
				class:active={nozzleType === 'laval'}
				onclick={() => (nozzleType = 'laval')}
			>
				Сопло Лаваля (с раструбом)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active-err={nozzleType === 'convergent'}
				onclick={() => (nozzleType = 'convergent')}
			>
				Обычное сужающееся сопло
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Давление в котле:</span>
			<input
				type="range"
				min="40"
				max="100"
				step="5"
				bind:value={chamberPressure}
				aria-label="Давление на входе в сопло"
			/>
			<span class="z-widget-val">{chamberPressure} атм</span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 280"
			aria-label="Схема работы сопла Лаваля: превращение температуры и давления в сверхзвуковую скорость"
		>
			<!-- Вертикальная линия критического сечения (горловины, M = 1) -->
			<line
				x1="230"
				y1="26"
				x2="230"
				y2="266"
				stroke="#f59e0b"
				stroke-width="1.2"
				stroke-dasharray="4 3"
			/>
			<text x="230" y="20" text-anchor="middle" fill="#f59e0b" font-size="8.4" font-weight="700">
				Горловина (M = 1.0)
			</text>

			<!-- Подписи зон -->
			<text x="140" y="34" text-anchor="middle" fill="var(--w-text-dim)" font-size="8">
				Конфузор (дозвук M &lt; 1)
			</text>
			{#if nozzleType === 'laval'}
				<text x="375" y="34" text-anchor="middle" fill="var(--w-text-dim)" font-size="8">
					Диффузор-раструб (сверхзвук M &gt; 1)
				</text>
			{/if}

			<!-- Внутренний канал сопла -->
			<polygon points={nozzlePaths.polygon} fill="rgba(243, 239, 230, 0.04)" />

			<!-- Летящие молекулы газа -->
			{#each particles as pt}
				<circle cx={pt.x} cy={pt.y} r="3.1" fill={pt.color} opacity="0.9" />
			{/each}

			<!-- Металлические стенки сопла -->
			<polyline
				points={nozzlePaths.topLine}
				fill="none"
				stroke="var(--w-text-main)"
				stroke-width="3"
				stroke-linecap="round"
			/>
			<polyline
				points={nozzlePaths.botLine}
				fill="none"
				stroke="var(--w-text-main)"
				stroke-width="3"
				stroke-linecap="round"
			/>

			<!-- Плашка параметров на выходе из сопла -->
			<g transform="translate(425, 12)">
				<rect
					x="0"
					y="0"
					width="142"
					height="32"
					rx="5"
					fill="var(--w-bg-card)"
					stroke={nozzleType === 'laval' ? '#38bdf8' : '#ef4444'}
					stroke-width="1"
				/>
				<text x="71" y="13" text-anchor="middle" fill="var(--w-text-main)" font-size="8.2" font-weight="700">
					На выходе: {exitStats.mach} М
				</text>
				<text x="71" y="25" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
					Температура струи: ~{exitStats.tempKelvin} K
				</text>
			</g>

			<!-- НИЖНИЙ БЛОК: Синхронные графики скорости (Маха), температуры и давления -->
			<rect
				x="56"
				y="192"
				width="468"
				height="74"
				rx="4"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
			/>

			<!-- Линия уровня M = 1 на графике -->
			<line
				x1="60"
				y1="241"
				x2="520"
				y2="241"
				stroke="var(--w-border-control)"
				stroke-dasharray="2 2"
			/>

			<!-- Кривые параметров вдоль оси сопла -->
			<polyline points={chartPaths.press} fill="none" stroke="#a855f7" stroke-width="1.6" stroke-dasharray="4 2" />
			<polyline points={chartPaths.temp} fill="none" stroke="#ef4444" stroke-width="2" />
			<polyline points={chartPaths.mach} fill="none" stroke="#38bdf8" stroke-width="2.4" />

			<!-- Легенда графиков -->
			<text x="66" y="204" fill="#38bdf8" font-size="7.8" font-weight="700">
				— Скорость (число Маха)
			</text>
			<text x="195" y="204" fill="#ef4444" font-size="7.8" font-weight="700">
				— Температура (тепловой хаос)
			</text>
			<text x="348" y="204" fill="#a855f7" font-size="7.8" font-weight="700">
				--- Давление
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if nozzleType === 'laval'}
				<b>Термодинамический обмен в раструбе Лаваля.</b> После прохождения горловины (M = 1) расширяющиеся стенки позволяют газу остыть (красная кривая падает) и превратить хаотическое дрожание молекул в направленный сверхзвуковой поток (синяя кривая взлетает вверх).
			{:else}
				<b>Запирание потока в обычном сопле.</b> Без расширяющегося раструба газ упирается в потолок скорости звука (M = 1.0) и вырывается наружу всё ещё раскалённым и недорасширенным — львиная доля тепловой энергии улетает впустую.
			{/if}
		</div>
	</div>
</div>

