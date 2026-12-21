<script>
	import '#lib/styles/widget.scss';

	// Геометрия общего SVG-холста
	const W = 580;
	const H = 256;

	// Геометрия левой части (маятник)
	const PIVOT_X = 115;
	const PIVOT_Y = 38;
	const ROD_LEN = 148;
	const G_OVER_L = 4.0; // ω₀² = g / l = 4 => ω₀ = 2 рад/с (период T ≈ 3.14 с)
	const OMEGA_0 = 2.0;

	// Геометрия правой части (графики энергий T, U, L, H)
	const PLOT_X = 248;
	const PLOT_Y = 28;
	const PLOT_W = 314;
	const PLOT_H = 192;
	const ZERO_Y = PLOT_Y + PLOT_H * 0.66; // Нулевая линия энергии (ниже неё L уходит в минус)
	const T_WINDOW = 6.283; // Два полных периода колебаний (~6.28 с)

	// Вычисляем максимальную полную энергию при предельной амплитуде 75° для фиксированного масштаба оси Y
	const MAX_AMP_RAD = (75 * Math.PI) / 180;
	const MAX_E_SCALE = G_OVER_L * (1 - Math.cos(MAX_AMP_RAD)) * 1.12;
	const E_UNIT_PX = (ZERO_Y - PLOT_Y - 8) / MAX_E_SCALE;

	// Состояние управления
	let ampDeg = $state(48);
	let playing = $state(true);
	let time = $state(0);
	let showH = $state(true);
	let showAction = $state(true);

	const PRESETS = Array(
		{ label: 'Малый угол (25°)', deg: 25 },
		{ label: 'Средний (48°)', deg: 48 },
		{ label: 'Размашистый (72°)', deg: 72 }
	);

	// Анимация колебаний
	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			time += 0.035;
		}, 30);
		return () => clearInterval(timer);
	});

	// Расчёт мгновенного состояния маятника и энергий (в единицах m·l² = 1)
	function calcState(tVal, ampRadians) {
		// Полная энергия E = (g/l) * (1 - cos(φ_max))
		const totalE = G_OVER_L * (1 - Math.cos(ampRadians));
		// Гармоническое приближение с сохранением точного энергетического баланса
		const phi = ampRadians * Math.cos(OMEGA_0 * tVal);
		const u = G_OVER_L * (1 - Math.cos(phi));
		const tKin = Math.max(0, totalE - u);
		const dir = -Math.sin(OMEGA_0 * tVal) >= 0 ? 1 : -1;
		const omega = dir * Math.sqrt(2 * tKin);
		const lagrangian = tKin - u;
		return {
			phi,
			omega,
			T: tKin,
			U: u,
			H: totalE,
			L: lagrangian
		};
	}

	const ampRad = $derived((ampDeg * Math.PI) / 180);
	const cur = $derived(calcState(time, ampRad));

	// Координаты груза маятника
	const bobX = $derived(PIVOT_X + ROD_LEN * Math.sin(cur.phi));
	const bobY = $derived(PIVOT_Y + ROD_LEN * Math.cos(cur.phi));
	const lowestY = PIVOT_Y + ROD_LEN;

	// Дуга траектории маятника от -ampRad до +ampRad
	const swingArcPath = $derived.by(() => {
		const x1 = PIVOT_X - ROD_LEN * Math.sin(ampRad);
		const y1 = PIVOT_Y + ROD_LEN * Math.cos(ampRad);
		const x2 = PIVOT_X + ROD_LEN * Math.sin(ampRad);
		const y2 = PIVOT_Y + ROD_LEN * Math.cos(ampRad);
		return `M ${x1.toFixed(1)} ${y1.toFixed(1)} A ${ROD_LEN} ${ROD_LEN} 0 0 0 ${x2.toFixed(1)} ${y2.toFixed(1)}`;
	});

	// Вектор мгновенной скорости груза (касательно к дуге)
	const velArrow = $derived.by(() => {
		const scale = 22;
		const vx = cur.omega * Math.cos(cur.phi) * scale;
		const vy = -cur.omega * Math.sin(cur.phi) * scale;
		return {
			x2: bobX + vx,
			y2: bobY + vy,
			visible: Math.abs(cur.omega) > 0.08
		};
	});

	// Построение кривых T(t), U(t), L(t), H(t) за скользящее окно T_WINDOW
	const curves = $derived.by(() => {
		const steps = 95;
		const tStart = Math.max(0, time - T_WINDOW * 0.78);
		const tEnd = tStart + T_WINDOW;

		const ptsT = Array();
		const ptsU = Array();
		const ptsL = Array();
		const ptsH = Array();
		const posPoly = Array();
		const negPoly = Array();

		let actionSum = 0;
		const dt = (time - tStart) / steps;

		for (let i = 0; i <= steps; i += 1) {
			const frac = i / steps;
			const tSample = tStart + frac * T_WINDOW;
			const px = PLOT_X + frac * PLOT_W;
			const st = calcState(tSample, ampRad);

			const yT = ZERO_Y - st.T * E_UNIT_PX;
			const yU = ZERO_Y - st.U * E_UNIT_PX;
			const yL = ZERO_Y - st.L * E_UNIT_PX;
			const yH = ZERO_Y - st.H * E_UNIT_PX;

			const cmd = i === 0 ? 'M' : 'L';
			ptsT.push(`${cmd}${px.toFixed(1)},${yT.toFixed(1)}`);
			ptsU.push(`${cmd}${px.toFixed(1)},${yU.toFixed(1)}`);
			ptsL.push(`${cmd}${px.toFixed(1)},${yL.toFixed(1)}`);
			ptsH.push(`${cmd}${px.toFixed(1)},${yH.toFixed(1)}`);

			// Раздельная заливка положительной (T > U) и отрицательной (T < U) зон L до текущего момента time
			if (tSample <= time + 0.001) {
				const yPos = Math.min(ZERO_Y, yL);
				const yNeg = Math.max(ZERO_Y, yL);
				posPoly.push(`${px.toFixed(1)},${yPos.toFixed(1)}`);
				negPoly.push(`${px.toFixed(1)},${yNeg.toFixed(1)}`);
			}
		}

		// Численный интеграл действия S = ∫ L dt от tStart до time
		const intSteps = 80;
		for (let j = 0; j < intSteps; j += 1) {
			const ts = tStart + ((j + 0.5) / intSteps) * (time - tStart);
			actionSum += calcState(ts, ampRad).L * dt;
		}

		const curFrac = (time - tStart) / T_WINDOW;
		const curPx = PLOT_X + curFrac * PLOT_W;

		const posFillPath =
			posPoly.length > 1
				? `M ${PLOT_X.toFixed(1)},${ZERO_Y.toFixed(1)} L ${posPoly.join(' L ')} L ${curPx.toFixed(1)},${ZERO_Y.toFixed(1)} Z`
				: '';

		const negFillPath =
			negPoly.length > 1
				? `M ${PLOT_X.toFixed(1)},${ZERO_Y.toFixed(1)} L ${negPoly.join(' L ')} L ${curPx.toFixed(1)},${ZERO_Y.toFixed(1)} Z`
				: '';

		return {
			dT: ptsT.join(' '),
			dU: ptsU.join(' '),
			dL: ptsL.join(' '),
			dH: ptsH.join(' '),
			posFillPath,
			negFillPath,
			curPx,
			curYT: ZERO_Y - cur.T * E_UNIT_PX,
			curYU: ZERO_Y - cur.U * E_UNIT_PX,
			curYL: ZERO_Y - cur.L * E_UNIT_PX,
			actionVal: actionSum
		};
	});

	function setPreset(deg) {
		ampDeg = deg;
	}

	function jumpToBottom() {
		playing = false;
		// Нижняя точка: φ = 0 => cos(ω₀ t) = 0 => t = π / (2 ω₀)
		time = Math.PI / (2 * OMEGA_0);
	}

	function jumpToPeak() {
		playing = false;
		// Крайняя точка: φ = φ_max => t = 0
		time = 0;
	}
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
			<button type="button" class="z-widget-btn" onclick={jumpToBottom}>
				Нижняя точка (T max)
			</button>
			<button type="button" class="z-widget-btn" onclick={jumpToPeak}>
				Крайняя точка (U max)
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Размах:</span>
			{#each PRESETS as p}
				<button
					type="button"
					class="z-widget-btn"
					class:active={ampDeg === p.deg}
					onclick={() => setPreset(p.deg)}
				>
					{p.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check">
				<input type="checkbox" bind:checked={showH} />
				<span>Сумма H = T + U</span>
			</label>
			<label class="z-widget-check cold">
				<input type="checkbox" bind:checked={showAction} />
				<span>Заливка действия S</span>
			</label>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение лагранжиана L = T - U и гамильтониана H = T + U на примере качающегося маятника"
		>
			<defs>
				<marker
					id="pendVelArrow"
					markerWidth="6"
					markerHeight="6"
					refX="5"
					refY="3"
					orient="auto"
				>
					<path d="M0,0 L6,3 L0,6 Z" fill="#38bdf8" />
				</marker>
			</defs>

			<!-- Заголовки левой и правой панелей -->
			<text
				x={PIVOT_X}
				y="16"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Маятник (координата φ и скорость φ̇)
			</text>

			<text
				x={PLOT_X + PLOT_W / 2}
				y="16"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Баланс энергий и лагранжиан L = T − U
			</text>

			<!-- ЛЕВАЯ ЧАСТЬ: МАЯТНИК -->
			<!-- Потолочная балка подвеса -->
			<line
				x1={PIVOT_X - 42}
				y1={PIVOT_Y}
				x2={PIVOT_X + 42}
				y2={PIVOT_Y}
				stroke="var(--w-border-control)"
				stroke-width="3"
				stroke-linecap="round"
			/>

			<!-- Вертикаль равновесия и уровень нулевой потенциальной энергии -->
			<line
				x1={PIVOT_X}
				y1={PIVOT_Y}
				x2={PIVOT_X}
				y2={lowestY + 14}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>
			<line
				x1="28"
				y1={lowestY}
				x2="205"
				y2={lowestY}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
			/>
			<text x="30" y={lowestY - 4} fill="var(--w-text-dim)" font-size="7.5">
				Уровень U = 0
			</text>

			<!-- Дуга возможного отклонения -->
			<path
				d={swingArcPath}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.2"
				stroke-dasharray="3,3"
			/>

			<!-- Индикатор высоты подъёма (потенциальная энергия U) -->
			{#if lowestY - bobY > 2}
				<line
					x1="46"
					y1={bobY}
					x2={bobX}
					y2={bobY}
					stroke="#a855f7"
					stroke-width="0.9"
					stroke-dasharray="2,2"
				/>
				<line
					x1="46"
					y1={bobY}
					x2="46"
					y2={lowestY}
					stroke="#a855f7"
					stroke-width="2"
				/>
				<text x="42" y={(bobY + lowestY) / 2 + 3} text-anchor="end" fill="#a855f7" font-size="7.5" font-weight="700">
					h (U)
				</text>
			{/if}

			<!-- Стержень маятника -->
			<line
				x1={PIVOT_X}
				y1={PIVOT_Y}
				x2={bobX}
				y2={bobY}
				stroke="var(--w-text-muted)"
				stroke-width="2"
			/>

			<!-- Шарнир подвеса -->
			<circle cx={PIVOT_X} cy={PIVOT_Y} r="4" fill="var(--w-accent)" />

			<!-- Вектор мгновенной скорости φ̇ -->
			{#if velArrow.visible}
				<line
					x1={bobX}
					y1={bobY}
					x2={velArrow.x2}
					y2={velArrow.y2}
					stroke="#38bdf8"
					stroke-width="2"
					marker-end="url(#pendVelArrow)"
				/>
			{/if}

			<!-- Груз маятника -->
			<circle
				cx={bobX}
				cy={bobY}
				r="11"
				fill="var(--w-accent)"
				stroke="var(--w-bg-stage)"
				stroke-width="2"
			/>

			<!-- Текущие значения угла и скорости под маятником -->
			<text x={PIVOT_X} y="224" text-anchor="middle" fill="var(--w-text-body)" font-size="8.2">
				Угол φ = {((cur.phi * 180) / Math.PI).toFixed(0)}° · Скорость φ̇ = {cur.omega.toFixed(2)} рад/с
			</text>
			<text x={PIVOT_X} y="238" text-anchor="middle" fill="var(--w-text-dim)" font-size="7.6">
				T = {cur.T.toFixed(2)} · U = {cur.U.toFixed(2)} · L = {cur.L.toFixed(2)}
			</text>

			<!-- ПРАВАЯ ЧАСТЬ: ГРАФИК ЭНЕРГИЙ -->
			<rect
				x={PLOT_X}
				y={PLOT_Y}
				width={PLOT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Нулевая линия E = 0 -->
			<line
				x1={PLOT_X}
				y1={ZERO_Y}
				x2={PLOT_X + PLOT_W}
				y2={ZERO_Y}
				stroke="var(--w-text-muted)"
				stroke-width="1"
			/>
			<text
				x={PLOT_X - 5}
				y={ZERO_Y + 3}
				text-anchor="end"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				0
			</text>
			<text
				x={PLOT_X - 5}
				y={PLOT_Y + 10}
				text-anchor="end"
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				+E
			</text>
			<text
				x={PLOT_X - 5}
				y={PLOT_Y + PLOT_H - 4}
				text-anchor="end"
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				−E
			</text>

			<!-- Заливка действия S = ∫ L dt (положительная и отрицательная полуволны) -->
			{#if showAction}
				{#if curves.posFillPath}
					<path d={curves.posFillPath} fill="#f59e0b" opacity="0.22" />
				{/if}
				{#if curves.negFillPath}
					<path d={curves.negFillPath} fill="#ef4444" opacity="0.22" />
				{/if}
			{/if}

			<!-- Постоянный уровень полной энергии H = T + U (гамильтониан) -->
			{#if showH}
				<path
					d={curves.dH}
					fill="none"
					stroke="var(--w-text-main)"
					stroke-width="1.4"
					stroke-dasharray="4,3"
				/>
			{/if}

			<!-- Кривая кинетической энергии T (голубой) -->
			<path
				d={curves.dT}
				fill="none"
				stroke="#38bdf8"
				stroke-width="1.6"
				opacity="0.85"
			/>

			<!-- Кривая потенциальной энергии U (фиолетовый) -->
			<path
				d={curves.dU}
				fill="none"
				stroke="#a855f7"
				stroke-width="1.6"
				opacity="0.85"
			/>

			<!-- Главная кривая: лагранжиан L = T - U (янтарный) -->
			<path
				d={curves.dL}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.6"
			/>

			<!-- Вертикальный маркер текущего момента времени t -->
			<line
				x1={curves.curPx}
				y1={PLOT_Y}
				x2={curves.curPx}
				y2={PLOT_Y + PLOT_H}
				stroke="var(--w-text-muted)"
				stroke-width="1"
				stroke-dasharray="2,2"
			/>

			<!-- Текущие точки на кривых T, U и L -->
			<circle cx={curves.curPx} cy={curves.curYT} r="3.2" fill="#38bdf8" />
			<circle cx={curves.curPx} cy={curves.curYU} r="3.2" fill="#a855f7" />
			<circle
				cx={curves.curPx}
				cy={curves.curYL}
				r="4.5"
				fill="var(--w-accent)"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<!-- Легенда внизу справа -->
			<line x1={PLOT_X} y1="236" x2={PLOT_X + 16} y2="236" stroke="#38bdf8" stroke-width="2" />
			<text x={PLOT_X + 20} y="239" fill="#38bdf8" font-size="7.6">T (движение)</text>

			<line x1={PLOT_X + 86} y1="236" x2={PLOT_X + 102} y2="236" stroke="#a855f7" stroke-width="2" />
			<text x={PLOT_X + 106} y="239" fill="#a855f7" font-size="7.6">U (высота)</text>

			<line x1={PLOT_X + 168} y1="236" x2={PLOT_X + 184} y2="236" stroke="var(--w-accent)" stroke-width="2.6" />
			<text x={PLOT_X + 188} y="239" fill="var(--w-accent)" font-size="7.6" font-weight="700">L = T − U</text>

			{#if showH}
				<line x1={PLOT_X + 244} y1="236" x2={PLOT_X + 260} y2="236" stroke="var(--w-text-main)" stroke-width="1.4" stroke-dasharray="3,2" />
				<text x={PLOT_X + 264} y="239" fill="var(--w-text-main)" font-size="7.6">H = T + U</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if cur.L > 0.08}
				<b>Сейчас преобладает движение (L = +{cur.L.toFixed(2)} &gt; 0):</b> маятник пролетает нижнюю точку на максимальной скорости, кинетическая энергия T выше потенциальной U.
			{:else if cur.L < -0.08}
				<b>Сейчас преобладает высота (L = {cur.L.toFixed(2)} &lt; 0):</b> маятник замер у края траектории, скорость почти нулевая, вся энергия запасена в U.
			{:else}
				<b>Точка равновесия энергий (L ≈ 0):</b> в этот миг кинетическая энергия движения T и потенциальная энергия высоты U сравнялись.
			{/if}
			{#if showAction}
				Площадь между кривой L и нулём — это <b>действие S</b> (накоплено {curves.actionVal.toFixed(2)}).
			{/if}
		</div>
	</div>
</div>
