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
	// 0: старт
	// 1: 1-й виток против ЧС до перехлёста (0° -> 185°)
	// 2: 1-й виток против ЧС почти до круга (185° -> 330°, красная поверх синей)
	// 3: переворот планки на 180° липучкой вверх (карандаш остаётся на 330° снизу справа, перекрестие сохраняется)
	// 4: 2-й виток ПРОТИВ часовой стрелки (+330°, итого 720°): вверху нити распрямляются, у левого края синяя ложится поверх красной!
	// 5: второй переворот планки на 180° (итого 360° планки, возврат липучкой вниз)
	let currentStep = $state(0);
	let lap1Progress = $state(0); // 0 .. 330°
	let flipProgress = $state(0); // 0 -> 1 (180°), 1 -> 2 (360°)
	let lap2Progress = $state(0); // 0 .. 330°
	let isAnimating = $state(false);
	let isLooping = $state(false); // бесконечный режим по кнопке Пуск/Пауза
	let animId = null;

	let geo = $derived.by(() => {
		const flipCos = Math.cos(flipProgress * Math.PI);
		const isFlipped = flipCos < 0; // true = липучка сверху

		// Карандаш ВСЕГДА движется против часовой стрелки: угол непрерывно растёт от START_DEG
		const deg = START_DEG + lap1Progress + lap2Progress;
		const rad = (-deg * Math.PI) / 180;
		const px = rx * Math.cos(rad);
		const py = ry * Math.sin(rad);

		const f1x = -cx, f1y = 0;
		const f2x = cx, f2y = 0;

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

		// Синяя (слева, к F1) и красная (справа, к F2) ветви
		const blueTan = getTangent(f1x, f1y, 1);
		const redTan = getTangent(f2x, f2y, -1);

		// Проверка геометрического пересечения отрезков нитей
		let crossPoint = null;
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

		// Какая нить лежит сверху при перехлёсте:
		// На 1-м витке (до переворота планки) -> красная поверх синей.
		// После 1-го переворота (0.5 <= flipProgress < 1.5):
		// - в самом конце 1-го витка (пока карандаш ещё внизу справа, lap2Progress < 25°) перекрестие ещё не распуталось (красная сверху),
		// - но после прохода через верхнюю дугу и нового перехлёста у левого края (lap2Progress > 150°) сверху уже СИНЯЯ нить!
		const blueOnTop = isFlipped && lap2Progress > 90;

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
			blueOnTop,
			flipCos,
			isFlipped,
			totalPencilDeg,
			plankDeg
		};
	});

	// Прочерчиваемая дуга текущего витка (против ЧС)
	let drawnArc = $derived.by(() => {
		const activeLap = lap2Progress > 0 ? lap2Progress : lap1Progress;
		const startOffset = lap2Progress > 0 ? START_DEG + lap1Progress : START_DEG;
		if (activeLap <= 0.5) return '';

		const steps = Math.max(2, Math.ceil(activeLap / 3));
		let d = '';
		for (let i = 0; i <= steps; i++) {
			const deg = startOffset + (activeLap * i) / steps;
			const a = (-deg * Math.PI) / 180;
			const x = (rx * Math.cos(a)).toFixed(2);
			const y = (ry * Math.sin(a)).toFixed(2);
			d += i === 0 ? `M ${x} ${y}` : ` L ${x} ${y}`;
		}
		return d;
	});

	function stopAnim() {
		if (animId) cancelAnimationFrame(animId);
		animId = null;
		isAnimating = false;
		isLooping = false;
	}

	function resetAll() {
		stopAnim();
		currentStep = 0;
		lap1Progress = 0;
		flipProgress = 0;
		lap2Progress = 0;
	}

	function toggleLoop() {
		if (isLooping) {
			stopAnim();
			return;
		}
		stopAnim();
		isLooping = true;
		isAnimating = true;

		let last = performance.now();
		// Внутренняя фаза бесконечного цикла:
		// 'lap1' (0..330) -> 'flip1' (0..1) -> 'lap2' (0..330) -> 'flip2' (1..2) -> сброс на новый цикл
		let phase = 'lap1';
		if (lap1Progress >= 330 && flipProgress < 1) phase = 'flip1';
		else if (flipProgress >= 1 && lap2Progress < 330) phase = 'lap2';
		else if (lap2Progress >= 330 && flipProgress < 2) phase = 'flip2';
		else if (flipProgress >= 2) {
			lap1Progress = 0;
			flipProgress = 0;
			lap2Progress = 0;
			phase = 'lap1';
		}

		function loop(now) {
			if (!isLooping) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			if (phase === 'lap1') {
				currentStep = lap1Progress < 185 ? 1 : 2;
				lap1Progress += dt * 95;
				if (lap1Progress >= 330) {
					lap1Progress = 330;
					phase = 'flip1';
				}
			} else if (phase === 'flip1') {
				currentStep = 3;
				flipProgress += dt * 1.3;
				if (flipProgress >= 1) {
					flipProgress = 1;
					phase = 'lap2';
				}
			} else if (phase === 'lap2') {
				currentStep = 4;
				lap2Progress += dt * 95;
				if (lap2Progress >= 330) {
					lap2Progress = 330;
					phase = 'flip2';
				}
			} else if (phase === 'flip2') {
				currentStep = 5;
				flipProgress += dt * 1.3;
				if (flipProgress >= 2) {
					// Бесшовный старт следующего 720°-цикла
					lap1Progress = 0;
					flipProgress = 0;
					lap2Progress = 0;
					phase = 'lap1';
				}
			}

			animId = requestAnimationFrame(loop);
		}
		animId = requestAnimationFrame(loop);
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
			<button class="z-widget-btn play-btn" class:active={isLooping} onclick={toggleLoop}>
				{isLooping ? 'Пауза' : 'Пуск'}
			</button>
			<button
				class="z-widget-btn"
				class:active={!isLooping && currentStep === 1}
				onclick={() => goToStep(1)}
			>
				1. Перехлёст
			</button>
			<button
				class="z-widget-btn"
				class:active={!isLooping && currentStep === 2}
				onclick={() => goToStep(2)}
			>
				2. Почти круг
			</button>
			<button
				class="z-widget-btn"
				class:active={!isLooping && currentStep === 3}
				onclick={() => goToStep(3)}
			>
				3. Переворот 180°
			</button>
			<button
				class="z-widget-btn"
				class:active={!isLooping && currentStep === 4}
				onclick={() => goToStep(4)}
			>
				4. 2-й виток ↺
			</button>
			<button
				class="z-widget-btn"
				class:active={!isLooping && currentStep === 5}
				onclick={() => goToStep(5)}
			>
				5. Возврат 360°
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
			aria-label="Непрерывное вращение против часовой стрелки на 720 градусов с двумя переворотами планки по 180 градусов"
		>
			<defs>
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

			<!-- Прочерчиваемая дуга -->
			{#if drawnArc}
				<path
					d={drawnArc}
					fill="none"
					stroke="var(--w-text-main)"
					stroke-width="2.5"
					stroke-linecap="round"
				/>
			{/if}

			<!-- КОГДА ПЛАНКА ЛИПУЧКОЙ ВВЕРХ: нити рисуются ПОД планкой (участки под ней скрыты) -->
			{#if geo.isFlipped}
				{#if geo.blueOnTop}
					<!-- Красная снизу, СИНЯЯ ПОВЕРХ КРАСНОЙ -->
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
				{:else}
					<!-- Сразу после 1-го переворота в точке 345° перекрестие ещё сохраняется (красная сверху) -->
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
				{/if}
			{/if}

			<!-- ПЛАНКА С ЛИПУЧКОЙ -->
			<g transform={`translate(0, 0) scale(1, ${Math.max(0.14, Math.abs(geo.flipCos))})`}>
				{#if !geo.isFlipped}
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
					? 'Липучка сверху · движение против ЧС ↺ (2-й такт)'
					: 'Липучка снизу · движение против ЧС ↺ (1-й такт)'}
			</text>

			<!-- КОГДА ПЛАНКА ЛИПУЧКОЙ ВНИЗ: нити рисуются ПОВЕРХ планки (до отверстий) -->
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
						stroke={geo.blueOnTop ? 'var(--w-accent-cold)' : 'var(--w-accent-err)'}
						stroke-width="1.5"
						stroke-dasharray="2 2"
					/>
					<text
						x="12"
						y="4"
						text-anchor="start"
						fill={geo.blueOnTop ? 'var(--w-accent-cold)' : 'var(--w-accent-err)'}
						font-size="10.5"
						font-weight="700"
					>
						{geo.blueOnTop ? 'Синяя поверх красной!' : 'Красная поверх синей!'}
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
				<b>Исходное положение:</b> старт у правого торца, планка липучкой вниз. Нажмите «Пуск» или пройдите этапы 1 → 5.
			{:else if currentStep === 1}
				<b>Этап 1 (первый перехлёст):</b> миновав левый край, красная нить нахлёстывается поверх синей.
			{:else if currentStep === 2}
				<b>Этап 2 (почти круг):</b> красная ветвь остаётся поверх синей до самого завершения 1-го витка.
			{:else if currentStep === 3}
				<b>Этап 3 (переворот на 180°):</b> планка повернулась липучкой вверх, перекрестие в этой точке ещё сохраняется.
			{:else if currentStep === 4}
				<b>Этап 4 (2-й виток против ЧС):</b> в верхней половине нити распрямились без пересечения, а у левого края <b>синяя нить</b> легла поверх красной!
			{:else if currentStep === 5}
				<b style="color: var(--w-accent);">Этап 5 (второй переворот, 360°):</b> планка вернулась липучкой вниз (360° за 720° пути карандаша).
			{/if}
		</span>
	</div>
</div>
