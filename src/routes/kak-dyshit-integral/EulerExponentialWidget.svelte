<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 256;

	const LEFT_X = 48;
	const LEFT_W = 224;
	const RIGHT_X = 332;
	const RIGHT_W = 224;

	const PLOT_Y = 34;
	const PLOT_H = 176;

	const EULER_E = Math.E;

	// Режимы: 'narcissus' (подбор основания a^x -> e^x) | 'kettle' (остывающий чайник)
	let mode = $state('narcissus');
	let baseA = $state(2.0); // основание показательной функции (1.5 .. 3.5)
	let xProbe = $state(1.2); // точка проверки касательной (0.2 .. 2.0)

	// Параметры чайника: начальный перепад 80°C (100°C чай в комнате 20°C)
	let vesselIdx = $state(1);
	const VESSELS = Array(
		{ id: 'glass', name: 'Тонкий стакан', k: 0.12, note: 'Быстро отдаёт тепло: через 8 мин остаётся 37% жара' },
		{ id: 'mug', name: 'Фарфоровая кружка', k: 0.05, note: 'Умеренное остывание: характерное время τ = 20 мин' },
		{ id: 'thermos', name: 'Термос', k: 0.012, note: 'Почти горизонталь: за час остывает совсем немного' }
	);

	const activeVessel = $derived(VESSELS[vesselIdx]);

	// Сцена 1: y = a^x и её производная y' = ln(a) * a^x
	const narGeom = $derived.by(() => {
		const maxX = 2.4;
		const maxY = 14;
		const lnA = Math.log(baseA);

		const toX = (x) => LEFT_X + (x / maxX) * LEFT_W;
		const toY = (y) => PLOT_Y + PLOT_H - (Math.min(maxY, y) / maxY) * PLOT_H;

		const toXR = (x) => RIGHT_X + (x / maxX) * RIGHT_W;
		const toYR = (y) => PLOT_Y + PLOT_H - (Math.min(maxY, y) / maxY) * PLOT_H;

		let ptsFunc = '';
		let ptsDeriv = '';
		const steps = 44;

		for (let i = 0; i <= steps; i += 1) {
			const x = (i / steps) * maxX;
			const y = Math.pow(baseA, x);
			const dy = lnA * y;
			ptsFunc += `${toX(x).toFixed(1)},${toY(y).toFixed(1)} `;
			ptsDeriv += `${toXR(x).toFixed(1)},${toYR(dy).toFixed(1)} `;
		}

		const curY = Math.pow(baseA, xProbe);
		const curDy = lnA * curY;

		// Отрезок касательной в точке xProbe
		const dxTan = 0.45;
		const xA = Math.max(0, xProbe - dxTan);
		const xB = Math.min(maxX, xProbe + dxTan);
		const yA = curY + curDy * (xA - xProbe);
		const yB = curY + curDy * (xB - xProbe);

		const yTicks = Array(0, 4, 8, 12);
		const yGridL = Array();
		const yGridR = Array();
		for (let i = 0; i < yTicks.length; i += 1) {
			yGridL.push({ val: yTicks[i], y: toY(yTicks[i]) });
			yGridR.push({ val: yTicks[i], y: toYR(yTicks[i]) });
		}

		const xTicks = Array(0, 0.5, 1.0, 1.5, 2.0);
		const xGridL = Array();
		const xGridR = Array();
		for (let i = 0; i < xTicks.length; i += 1) {
			xGridL.push({ val: xTicks[i].toFixed(1), x: toX(xTicks[i]) });
			xGridR.push({ val: xTicks[i].toFixed(1), x: toXR(xTicks[i]) });
		}

		const isEuler = Math.abs(baseA - EULER_E) < 0.015;

		return {
			lnA,
			isEuler,
			ptsFunc: ptsFunc.trim(),
			ptsDeriv: ptsDeriv.trim(),
			curY,
			curDy,
			cxL: toX(xProbe),
			cyL: toY(curY),
			cxR: toXR(xProbe),
			cyR: toYR(curDy),
			tanX1: toX(xA),
			tanY1: toY(Math.max(0, yA)),
			tanX2: toX(xB),
			tanY2: toY(Math.min(maxY, yB)),
			yGridL,
			xGridL,
			yGridR,
			xGridR
		};
	});

	// Сцена 2: Остывающий чайник T(t) = 20 + 80 * e^(-k*t) и скорость остывания dT/dt = -80*k * e^(-k*t)
	const kettleGeom = $derived.by(() => {
		const maxT = 60; // 60 минут
		const k = activeVessel.k;

		const toXL = (t) => LEFT_X + (t / maxT) * LEFT_W;
		const toYL = (temp) => PLOT_Y + PLOT_H - (temp / 110) * PLOT_H;

		const toXR = (t) => RIGHT_X + (t / maxT) * RIGHT_W;
		const toYR = (rate) => PLOT_Y + ((2 - rate) / 12) * PLOT_H; // от +2 до -10 °C/мин

		let ptsTemp = '';
		let ptsRate = '';
		const steps = 48;

		for (let i = 0; i <= steps; i += 1) {
			const t = (i / steps) * maxT;
			const temp = 20 + 80 * Math.exp(-k * t);
			const rate = -80 * k * Math.exp(-k * t);
			ptsTemp += `${toXL(t).toFixed(1)},${toYL(temp).toFixed(1)} `;
			ptsRate += `${toXR(t).toFixed(1)},${toYR(rate).toFixed(1)} `;
		}

		const tau = 1 / k;
		const tempAt30 = 20 + 80 * Math.exp(-k * 30);

		const yTicksL = Array(20, 40, 60, 80, 100);
		const yGridL = Array();
		for (let i = 0; i < yTicksL.length; i += 1) {
			yGridL.push({ val: yTicksL[i], y: toYL(yTicksL[i]) });
		}

		const yTicksR = Array(0, -3, -6, -9);
		const yGridR = Array();
		for (let i = 0; i < yTicksR.length; i += 1) {
			yGridR.push({ val: yTicksR[i], y: toYR(yTicksR[i]) });
		}

		const xTicks = Array(0, 15, 30, 45, 60);
		const xGridL = Array();
		const xGridR = Array();
		for (let i = 0; i < xTicks.length; i += 1) {
			xGridL.push({ val: xTicks[i], x: toXL(xTicks[i]) });
			xGridR.push({ val: xTicks[i], x: toXR(xTicks[i]) });
		}

		return {
			tau,
			tempAt30,
			ptsTemp: ptsTemp.trim(),
			ptsRate: ptsRate.trim(),
			roomY: toYL(20),
			zeroRY: toYR(0),
			yGridL,
			xGridL,
			yGridR,
			xGridR
		};
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'narcissus'}
				onclick={() => (mode = 'narcissus')}
			>
				1. Зеркало Эйлера (aˣ)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'kettle'}
				onclick={() => (mode = 'kettle')}
			>
				2. Остывающий чай (e⁻ᵏᵗ)
			</button>
		</div>

		{#if mode === 'narcissus'}
			<div class="z-widget-group">
				<span class="z-widget-label">Основание a: <b>{baseA.toFixed(3)}</b></span>
				<input type="range" min="1.5" max="3.5" step="0.05" bind:value={baseA} />
			</div>

			<div class="z-widget-group">
				<button
					type="button"
					class="z-widget-btn"
					class:active={narGeom.isEuler}
					onclick={() => (baseA = Number(EULER_E.toFixed(3)))}
				>
					Поймать e ≈ 2.718
				</button>
			</div>
		{:else}
			<div class="z-widget-group">
				{#each VESSELS as v, idx}
					<button
						type="button"
						class="z-widget-btn"
						class:active={vesselIdx === idx}
						onclick={() => (vesselIdx = idx)}
					>
						{v.name}
					</button>
				{/each}
			</div>
		{/if}
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение показательной функции и её производной, а также график остывания чая"
		>
			{#if mode === 'narcissus'}
				<!-- СЦЕНА 1: СРАВНЕНИЕ y = a^x И ПРОИЗВОДНОЙ y' -->
				<text
					x={LEFT_X + LEFT_W / 2}
					y="18"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="9.5"
					font-weight="700"
				>
					1. Сама функция: y = {baseA.toFixed(2)}ˣ
				</text>

				<rect
					x={LEFT_X}
					y={PLOT_Y}
					width={LEFT_W}
					height={PLOT_H}
					fill="rgba(255, 255, 255, 0.015)"
					stroke="var(--w-border-control)"
					stroke-width="1"
				/>

				{#each narGeom.yGridL as yg}
					<line
						x1={LEFT_X}
						y1={yg.y}
						x2={LEFT_X + LEFT_W}
						y2={yg.y}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					<text
						x={LEFT_X - 5}
						y={yg.y + 3}
						text-anchor="end"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{yg.val}
					</text>
				{/each}

				{#each narGeom.xGridL as xg}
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
						{xg.val}
					</text>
				{/each}

				<polyline
					points={narGeom.ptsFunc}
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2.6"
				/>

				<!-- Касательная в точке x = 1.2 -->
				<line
					x1={narGeom.tanX1}
					y1={narGeom.tanY1}
					x2={narGeom.tanX2}
					y2={narGeom.tanY2}
					stroke="#22c55e"
					stroke-width="1.6"
					stroke-dasharray="4,2"
				/>

				<circle
					cx={narGeom.cxL}
					cy={narGeom.cyL}
					r="4"
					fill="var(--w-accent)"
					stroke="var(--w-bg-stage)"
					stroke-width="1.3"
				/>

				<text
					x={LEFT_X + LEFT_W / 2}
					y="242"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
				>
					Высота в точке x=1.2: y = {narGeom.curY.toFixed(2)}
				</text>

				<!-- ПРАВЫЙ ГРАФИК: ПРОИЗВОДНАЯ -->
				<text
					x={RIGHT_X + RIGHT_W / 2}
					y="18"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="9.5"
					font-weight="700"
				>
					2. Производная: y' = {narGeom.lnA.toFixed(2)} · {baseA.toFixed(2)}ˣ
				</text>

				<rect
					x={RIGHT_X}
					y={PLOT_Y}
					width={RIGHT_W}
					height={PLOT_H}
					fill="rgba(255, 255, 255, 0.015)"
					stroke="var(--w-border-control)"
					stroke-width="1"
				/>

				{#each narGeom.yGridR as yg}
					<line
						x1={RIGHT_X}
						y1={yg.y}
						x2={RIGHT_X + RIGHT_W}
						y2={yg.y}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					<text
						x={RIGHT_X - 5}
						y={yg.y + 3}
						text-anchor="end"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{yg.val}
					</text>
				{/each}

				{#each narGeom.xGridR as xg}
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
						{xg.val}
					</text>
				{/each}

				<!-- Призрак исходной функции для наглядного сравнения -->
				<polyline
					points={narGeom.ptsDeriv}
					fill="none"
					stroke={narGeom.isEuler ? '#22c55e' : '#38bdf8'}
					stroke-width="2.6"
				/>

				<circle
					cx={narGeom.cxR}
					cy={narGeom.cyR}
					r="4"
					fill={narGeom.isEuler ? '#22c55e' : '#38bdf8'}
					stroke="var(--w-bg-stage)"
					stroke-width="1.3"
				/>

				<text
					x={RIGHT_X + RIGHT_W / 2}
					y="242"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
				>
					Наклон в точке x=1.2: y' = {narGeom.curDy.toFixed(2)} {narGeom.isEuler ? '(совпало!)' : ''}
				</text>
			{:else}
				<!-- СЦЕНА 2: ОСТЫВАЮЩИЙ ЧАЙ -->
				<text
					x={LEFT_X + LEFT_W / 2}
					y="18"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="9.5"
					font-weight="700"
				>
					1. Температура чая T(t) (°C)
				</text>

				<rect
					x={LEFT_X}
					y={PLOT_Y}
					width={LEFT_W}
					height={PLOT_H}
					fill="rgba(255, 255, 255, 0.015)"
					stroke="var(--w-border-control)"
					stroke-width="1"
				/>

				{#each kettleGeom.yGridL as yg}
					<line
						x1={LEFT_X}
						y1={yg.y}
						x2={LEFT_X + LEFT_W}
						y2={yg.y}
						stroke={yg.val === 20 ? '#22c55e' : 'var(--w-border-subtle)'}
						stroke-width={yg.val === 20 ? '1.3' : '1'}
						stroke-dasharray={yg.val === 20 ? '4,3' : 'none'}
					/>
					<text
						x={LEFT_X - 5}
						y={yg.y + 3}
						text-anchor="end"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{yg.val}°
					</text>
				{/each}

				{#each kettleGeom.xGridL as xg}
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
						{xg.val} м
					</text>
				{/each}

				<text
					x={LEFT_X + LEFT_W - 4}
					y={kettleGeom.roomY - 4}
					text-anchor="end"
					fill="#22c55e"
					font-size="7.5"
					font-weight="700"
				>
					Комната 20°C
				</text>

				<polyline
					points={kettleGeom.ptsTemp}
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2.6"
				/>

				<text
					x={LEFT_X + LEFT_W / 2}
					y="242"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
				>
					Через 30 мин температура: {kettleGeom.tempAt30.toFixed(1)}°C
				</text>

				<!-- ПРАВЫЙ ГРАФИК: СКОРОСТЬ ОСТЫВАНИЯ -->
				<text
					x={RIGHT_X + RIGHT_W / 2}
					y="18"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="9.5"
					font-weight="700"
				>
					2. Производная: скорость остывания (°C/мин)
				</text>

				<rect
					x={RIGHT_X}
					y={PLOT_Y}
					width={RIGHT_W}
					height={PLOT_H}
					fill="rgba(255, 255, 255, 0.015)"
					stroke="var(--w-border-control)"
					stroke-width="1"
				/>

				{#each kettleGeom.yGridR as yg}
					<line
						x1={RIGHT_X}
						y1={yg.y}
						x2={RIGHT_X + RIGHT_W}
						y2={yg.y}
						stroke={yg.val === 0 ? 'var(--w-text-muted)' : 'var(--w-border-subtle)'}
						stroke-width={yg.val === 0 ? '1.3' : '1'}
					/>
					<text
						x={RIGHT_X - 5}
						y={yg.y + 3}
						text-anchor="end"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{yg.val}
					</text>
				{/each}

				{#each kettleGeom.xGridR as xg}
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
						{xg.val} м
					</text>
				{/each}

				<polyline
					points={kettleGeom.ptsRate}
					fill="none"
					stroke="#38bdf8"
					stroke-width="2.6"
				/>

				<text
					x={RIGHT_X + RIGHT_W / 2}
					y="242"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
				>
					Повторяет форму экспоненты (ниже нуля)
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if mode === 'narcissus'}
				<b>Зеркало Эйлера:</b> при $a = 2$ производная отстаёт от функции ($y' = 0.69 \cdot 2^x$), при $a = 3$ — обгоняет ($y' = 1.10 \cdot 3^x$). Нажмите <b>«Поймать e ≈ 2.718»</b> — и высота функции в каждой точке станет в точности равна крутизне её подъёма!
			{:else}
				<b>{activeVessel.name}:</b> {activeVessel.note}. Обратите внимание: график скорости остывания справа — это та же самая экспонента e в степени kt, только перевёрнутая вниз.
			{/if}
		</div>
	</div>
</div>

