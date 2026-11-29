<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Геометрия установки (1 см = 7 px)
	const C_CM = 15;
	const A_CM = 25;
	const B_CM = 20;
	const SCALE = 7;

	const cx = C_CM * SCALE; // 105 px
	const rx = A_CM * SCALE; // 175 px
	const ry = B_CM * SCALE; // 140 px
	const PENCIL_R = 9;

	// Старт: 15° над правым торцом линейки
	const START_DEG = 15;

	// Этапы:
	// 0: старт (+15° вверху справа, липучка снизу)
	// 1: 1-й виток против ЧС до перехлёста (+15° -> +200°)
	// 2: 1-й виток против ЧС почти до круга (+200° -> +345°, т.е. -15° снизу справа, красная поверх синей)
	// 3: переворот планки на 180° липучкой вверх (карандаш остаётся на -15° снизу справа, перехлёст исчезает!)
	// 4: 2-й виток ПО часовой стрелке (-15° -> -345°, т.е. +15° вверху справа; перехлёст вверху, синяя поверх красной!)
	// 5: второй переворот планки в том же направлении на 180° (итого 360° планки, возврат липучкой вниз без перехлёста)
	let currentStep = $state(0);
	let lap1Progress = $state(0); // 0 .. 330° (путь на 1-м витке против ЧС)
	let flipProgress = $state(0); // 0 -> 1 (180°), 1 -> 2 (360°)
	let lap2Progress = $state(0); // 0 .. 330° (путь на 2-м витке по ЧС)
	let isAnimating = $state(false);
	let animId = null;

	let geo = $derived.by(() => {
		const flipCos = Math.cos(flipProgress * Math.PI);
		const isFlipped = flipCos < 0; // true = липучка сверху

		// Текущий математический угол карандаша (положительный вверх от оси X)
		let deg = START_DEG;
		if (flipProgress < 1 && lap2Progress === 0) {
			// Виток 1: против ЧС (+15° -> +345°, что равно -15°)
			deg = START_DEG + lap1Progress;
		} else {
			// Виток 2: карандаш остаётся в точке 345° (-15°) и идёт ПО ЧС (-15° -> -345°, что равно +15°)
			const startLap2Deg = START_DEG + lap1Progress - 360; // -15°
			deg = startLap2Deg - lap2Progress;
		}

		const rad = (-deg * Math.PI) / 180;
		const px = rx * Math.cos(rad);
		const py = ry * Math.sin(rad);

		const f1x = -cx, f1y = 0;
		const f2x = cx, f2y = 0;

		// Сторона обхвата карандаша:
		// До переворота (flipProgress < 0.5): синяя слева (+1), красная справа (-1) -> пересечение при y > 0 (внизу)
		// После 1-го переворота (0.5 <= flipProgress < 1.5): обхват инвертирован (-1 и +1) -> внизу (y > 0) перехлёста нет, пересечение при y < 0 (вверху)!
		// После 2-го переворота (flipProgress >= 1.5): снова (+1 и -1) -> вверху (y < 0) перехлёста нет!
		const sideSign = flipProgress < 0.5 ? 1 : flipProgress < 1.5 ? -1 : 1;

		function getTangent(fx, fy, side) {
			const dx = fx - px;
			const dy = fy - py;
			const d = Math.hypot(dx, dy);
			const r = Math.min(PENCIL_R, d * 0.85);
			const baseAngle = Math.atan2(dy, dx);
			const offset = Math.acos(r / d);
			const tAngle = baseAngle + side * offset;
			return {
				tx: px + r * Math.cos(tAngle),
				ty: py + r * Math.sin(tAngle)
			};
		}

		const blueTan = getTangent(f1x, f1y, 1 * sideSign);
		const redTan = getTangent(f2x, f2y, -1 * sideSign);

		// Проверка геометрического пересечения отрезков нитей
		let crossPoint = null;
		const isFlippingNow =
			(flipProgress > 0.05 && flipProgress < 0.95) ||
			(flipProgress > 1.05 && flipProgress < 1.95);

		if (!isFlippingNow) {
			const x1 = f1x, y1 = f1y, x2 = blueTan.tx, y2 = blueTan.ty;
			const x3 = f2x, y3 = f2y, x4 = redTan.tx, y4 = redTan.ty;
			const denom = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4);

			if (Math.abs(denom) > 0.001) {
				const t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / denom;
				const u = -((x1 - x2) * (y1 - y3) - (y1 - y2) * (x1 - x3)) / denom;
				if (t >= 0 && t <= 1 && u >= 0 && u <= 1) {
					crossPoint = {
						x: x1 + t * (x2 - x1),
						y: y1 + t * (y2 - y1)
					};
				}
			}
		}

		// Отображаемый суммарный путь карандаша (до 720° к концу 2-го витка)
		const totalPencilDeg = Math.round(((lap1Progress + lap2Progress) / 660) * 720);
		const plankDeg = Math.round(flipProgress * 180);

		return {
			px,
			py,
			f1x,
			f1y,
			f2x,
			f2y,
			blueTan,
			redTan,
			crossPoint,
			isCrossed: crossPoint !== null,
			flipCos,
			isFlipped,
			totalPencilDeg,
			plankDeg
		};
	});

	// Прочерчиваемая дуга:
	// На этапах 1-2 рисуем след 1-го витка.
	// На этапе 3 (при перевороте) убираем траекторию, чтобы не сбивать с толку.
	// На этапе 4 рисуем новый след 2-го витка по часовой стрелке.
	let drawnArc = $derived.by(() => {
		if (flipProgress > 0 && lap2Progress === 0) return '';

		if (flipProgress === 0) {
			if (lap1Progress <= 0.5) return '';
			const steps = Math.max(2, Math.ceil(lap1Progress / 3));
			let d = '';
			for (let i = 0; i <= steps; i++) {
				const deg = START_DEG + (lap1Progress * i) / steps;
				const a = (-deg * Math.PI) / 180;
				const x = (rx * Math.cos(a)).toFixed(2);
				const y = (ry * Math.sin(a)).toFixed(2);
				d += i === 0 ? `M ${x} ${y}` : ` L ${x} ${y}`;
			}
			return d;
		} else {
			if (lap2Progress <= 0.5 || flipProgress > 1) return '';
			const startLap2Deg = START_DEG + lap1Progress - 360; // -15°
			const steps = Math.max(2, Math.ceil(lap2Progress / 3));
			let d = '';
			for (let i = 0; i <= steps; i++) {
				const deg = startLap2Deg - (lap2Progress * i) / steps;
				const a = (-deg * Math.PI) / 180;
				const x = (rx * Math.cos(a)).toFixed(2);
				const y = (ry * Math.sin(a)).toFixed(2);
				d += i === 0 ? `M ${x} ${y}` : ` L ${x} ${y}`;
			}
			return d;
		}
	});

	function stopAnim() {
		if (animId) cancelAnimationFrame(animId);
		animId = null;
		isAnimating = false;
	}

	function resetAll() {
		stopAnim();
		currentStep = 0;
		lap1Progress = 0;
		flipProgress = 0;
		lap2Progress = 0;
	}

	function goToStep(step) {
		stopAnim();

		if (step === 1) {
			lap1Progress = 0;
			flipProgress = 0;
			lap2Progress = 0;
			currentStep = 1;
			animateValue(() => lap1Progress, (v) => (lap1Progress = v), 185, 85);
		} else if (step === 2) {
			if (lap1Progress < 185 || flipProgress > 0 || lap2Progress > 0) {
				lap1Progress = 185;
				flipProgress = 0;
				lap2Progress = 0;
			}
			currentStep = 2;
			animateValue(() => lap1Progress, (v) => (lap1Progress = v), 330, 85);
		} else if (step === 3) {
			lap1Progress = 330;
			flipProgress = 0;
			lap2Progress = 0;
			currentStep = 3;
			animateValue(() => flipProgress, (v) => (flipProgress = v), 1, 1.1);
		} else if (step === 4) {
			lap1Progress = 330;
			flipProgress = 1;
			lap2Progress = 0;
			currentStep = 4;
			animateValue(() => lap2Progress, (v) => (lap2Progress = v), 330, 85);
		} else if (step === 5) {
			lap1Progress = 330;
			flipProgress = 1;
			lap2Progress = 330;
			currentStep = 5;
			animateValue(() => flipProgress, (v) => (flipProgress = v), 2, 1.1);
		}
	}

	function animateValue(getter, setter, target, speedPerSec) {
		isAnimating = true;
		let last = performance.now();

		function loop(now) {
			if (!isAnimating) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			const next = getter() + dt * speedPerSec;
			if (next >= target) {
				setter(target);
				isAnimating = false;
				return;
			}
			setter(next);
			animId = requestAnimationFrame(loop);
		}
		animId = requestAnimationFrame(loop);
	}

	onMount(() => {
		resetAll();
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={currentStep === 1}
				onclick={() => goToStep(1)}
			>
				1. До перехлёста
			</button>
			<button
				class="z-widget-btn"
				class:active={currentStep === 2}
				onclick={() => goToStep(2)}
			>
				2. Почти круг
			</button>
			<button
				class="z-widget-btn"
				class:active={currentStep === 3}
				onclick={() => goToStep(3)}
			>
				3. Переворот (180°)
			</button>
			<button
				class="z-widget-btn"
				class:active={currentStep === 4}
				onclick={() => goToStep(4)}
			>
				4. Виток по ЧС
			</button>
			<button
				class="z-widget-btn"
				class:active={currentStep === 5}
				onclick={() => goToStep(5)}
			>
				5. Возврат (360°)
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span>Карандаш: <strong>{geo.totalPencilDeg}°</strong></span>
			<span style="color: var(--w-text-dim);">|</span>
			<span>Планка: <strong>{geo.plankDeg}°</strong></span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-230 -165 460 330"
			ondblclick={resetAll}
			role="img"
			aria-label="Спинорный цикл: 720 градусов карандаша с разворотом направления и 360 градусов поворота планки"
		>
			<defs>
				<!-- Косая штриховка для ленты-липучки -->
				<pattern
					id="velcroHatch"
					width="6"
					height="6"
					patternTransform="rotate(45 0 0)"
					patternUnits="userSpaceOnUse"
				>
					<line x1="0" y1="0" x2="0" y2="6" stroke="#f59e0b" stroke-width="1.8" opacity="0.65" />
				</pattern>
			</defs>

			<!-- Поверхность стола -->
			<rect
				x="-215"
				y="-155"
				width="430"
				height="310"
				rx="6"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>

			<!-- Оси -->
			<line x1="-200" y1="0" x2="200" y2="0" stroke="var(--w-border-control)" stroke-dasharray="4 4" />
			<line x1="0" y1="-148" x2="0" y2="148" stroke="var(--w-border-control)" stroke-dasharray="4 4" />

			<!-- Пунктирный контур эллипса -->
			<ellipse
				cx="0"
				cy="0"
				rx={rx}
				ry={ry}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.2"
				stroke-dasharray="3 4"
				opacity="0.6"
			/>

			<!-- Активная прочерчиваемая дуга карандаша (скрывается на этапе 3, чтобы не сбивать с толку) -->
			{#if drawnArc}
				<path
					d={drawnArc}
					fill="none"
					stroke="var(--w-text-main)"
					stroke-width="2.5"
					stroke-linecap="round"
				/>
			{/if}

			<!-- КОГДА ПЛАНКА ЛИПУЧКОЙ ВВЕРХ:
			     1. Нити рисуются ПОД прямоугольником планки (скрывая отрезки под ней).
			     2. При перехлёсте в верхней полуплоскости СИНЯЯ линия проходит ПОВЕРХ КРАСНОЙ! -->
			{#if geo.isFlipped}
				<line
					x1={geo.f2x}
					y1={geo.f2y}
					x2={geo.redTan.tx}
					y2={geo.redTan.ty}
					stroke="var(--w-accent-err)"
					stroke-width="2.6"
					stroke-linecap="round"
				/>
				<line
					x1={geo.f1x}
					y1={geo.f1y}
					x2={geo.blueTan.tx}
					y2={geo.blueTan.ty}
					stroke="var(--w-accent-cold)"
					stroke-width="2.6"
					stroke-linecap="round"
				/>
			{/if}

			<!-- ПЛАНКА С ЛИПУЧКОЙ -->
			<g transform={`translate(0, 0) scale(1, ${Math.max(0.14, Math.abs(geo.flipCos))})`}>
				{#if !geo.isFlipped}
					<!-- ЛИЦЕВАЯ СТОРОНА (липучка снизу) -->
					<rect
						x={-cx - 22}
						y="-11"
						width={(cx + 22) * 2}
						height="22"
						rx="3"
						fill="#292520"
						stroke="#78716c"
						stroke-width="1.3"
					/>
					{#each Array.from({ length: 25 }, (_, i) => -120 + i * 10) as tickX}
						<line
							x1={tickX}
							y1="11"
							x2={tickX}
							y2={tickX % 50 === 0 ? 4 : 7}
							stroke="#a8a29e"
							stroke-width="0.9"
						/>
					{/each}
				{:else}
					<!-- ИЗНАНОЧНАЯ СТОРОНА (липучка сверху — заштрихованный прямоугольник, скрывающий нити и узелки) -->
					<rect
						x={-cx - 22}
						y="-11"
						width={(cx + 22) * 2}
						height="22"
						rx="3"
						fill="#1c1917"
						stroke="var(--w-accent)"
						stroke-width="1.4"
					/>
					<rect
						x={-cx - 20}
						y="-9"
						width={(cx + 20) * 2}
						height="18"
						rx="2"
						fill="url(#velcroHatch)"
					/>
				{/if}
			</g>

			<!-- Подпись состояния планки -->
			<text
				x="0"
				y="24"
				text-anchor="middle"
				fill={geo.isFlipped ? 'var(--w-accent)' : 'var(--w-text-muted)'}
				font-size="10"
				font-weight={geo.isFlipped ? '600' : '400'}
			>
				{geo.isFlipped
					? 'Липучка сверху · движение по часовой стрелке ↻'
					: 'Липучка снизу · движение против часовой стрелки ↺'}
			</text>

			<!-- КОГДА ПЛАНКА ЛИПУЧКОЙ ВНИЗ:
			     1. Нити рисуются ПОВЕРХ планки (до отверстий).
			     2. При перехлёсте в нижней полуплоскости КРАСНАЯ линия проходит ПОВЕРХ СИНЕЙ! -->
			{#if !geo.isFlipped}
				<line
					x1={geo.f1x}
					y1={geo.f1y}
					x2={geo.blueTan.tx}
					y2={geo.blueTan.ty}
					stroke="var(--w-accent-cold)"
					stroke-width="2.6"
					stroke-linecap="round"
				/>
				<line
					x1={geo.f2x}
					y1={geo.f2y}
					x2={geo.redTan.tx}
					y2={geo.redTan.ty}
					stroke="var(--w-accent-err)"
					stroke-width="2.6"
					stroke-linecap="round"
				/>
				{#if Math.abs(geo.flipCos) > 0.35}
					<circle cx={geo.f1x} cy={geo.f1y} r="3.5" fill="#181613" stroke="var(--w-accent-cold)" stroke-width="1.5" />
					<circle cx={geo.f2x} cy={geo.f2y} r="3.5" fill="#181613" stroke="var(--w-accent-err)" stroke-width="1.5" />
				{/if}
			{/if}

			<!-- Скруглённый обхват нити вокруг корпуса карандаша -->
			<circle
				cx={geo.px}
				cy={geo.py}
				r={PENCIL_R + 1}
				fill="none"
				stroke="#a855f7"
				stroke-width="2.2"
				opacity="0.85"
			/>

			<!-- Подсветка точки перехлёста -->
			{#if geo.crossPoint}
				<g transform={`translate(${geo.crossPoint.x}, ${geo.crossPoint.y})`}>
					<circle
						r="8"
						fill="none"
						stroke={geo.isFlipped ? 'var(--w-accent-cold)' : 'var(--w-accent-err)'}
						stroke-width="1.5"
						stroke-dasharray="2 2"
					/>
					<text
						x="12"
						y="4"
						text-anchor="start"
						fill={geo.isFlipped ? 'var(--w-accent-cold)' : 'var(--w-accent-err)'}
						font-size="10.5"
						font-weight="700"
					>
						{geo.isFlipped ? 'Синяя поверх красной!' : 'Красная поверх синей!'}
					</text>
				</g>
			{/if}

			<!-- Тело карандаша -->
			<g transform={`translate(${geo.px}, ${geo.py})`}>
				<circle r={PENCIL_R} fill="#f59e0b" stroke="#b45309" stroke-width="1.5" />
				<circle r={PENCIL_R * 0.62} fill="#e2d8c3" />
				<circle r={PENCIL_R * 0.25} fill="#181613" />
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if currentStep === 0}
				<b>Исходное положение:</b> карандаш у правого торца сверху, планка липучкой вниз. Пройдите этапы 1 → 5.
			{:else if currentStep === 1}
				<b>Этап 1 (против ЧС, до перехлёста):</b> карандаш прошёл верхнюю дугу и вошёл в нижнюю полуплоскость — начинается нахлёст.
			{:else if currentStep === 2}
				<b>Этап 2 (почти полный круг):</b> карандаш внизу справа (чуть не доходя до 360°), красная нить лежит поверх синей.
			{:else if currentStep === 3}
				<b>Этап 3 (переворот планки на 180°):</b> карандаш остался снизу, липучка повернулась к нам, перехлёст исчез!
			{:else if currentStep === 4}
				<b>Этап 4 (виток по часовой стрелке):</b> карандаш пошёл вниз и налево, в верхней половине <b>синяя нить</b> прошла поверх красной и вернулась к правому краю.
			{:else if currentStep === 5}
				<b style="color: var(--w-accent);">Этап 5 (второй переворот, 360°):</b> планка повернулась в ту же сторону ещё на 180° (липучкой вниз), распутав перехлёст!
			{/if}
		</span>
	</div>
</div>
