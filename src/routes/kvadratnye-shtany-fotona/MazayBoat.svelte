<script>
	import '#lib/styles/widget.scss';

	// Масса зайца (кг) при фиксированной массе лодки с дедом Мазаем (100 кг)
	let hareMass = $state(4);
	const BOAT_MASS = 100;

	// Прогресс прыжка от 0 (на руках у Мазая на корме) до 1 (упёрся в носовой борт)
	let progress = $state(0);
	let isPlaying = $state(false);

	// Геометрия сцены
	const W = 640;
	const H = 290;
	const WATER_Y = 205;
	const BOAT_LEN = 270; // Длина внутреннего пространства лодки в пикселях
	const CM_X = 320;     // Неподвижная координата центра масс системы

	// Вычисляем координаты лодки, зайца и центров масс
	let physics = $derived.by(() => {
		const totalMass = BOAT_MASS + hareMass;

		// В начале (progress = 0) заяц на корме (-BOAT_LEN / 2 от центра лодки),
		// в конце (progress = 1) на носу (+BOAT_LEN / 2 от центра лодки).
		const hareRelToBoat = -BOAT_LEN / 2 + progress * BOAT_LEN;

		// Из условия неподвижности общего центра масс:
		// M * x_boat + m * (x_boat + hareRelToBoat) = CM_X * (M + m)
		const boatCenterX = CM_X - (hareMass / totalMass) * hareRelToBoat;
		const hareX = boatCenterX + hareRelToBoat;

		// Начальное положение центра лодки (для отрисовки призрачного контура старта)
		const initialBoatCenterX = CM_X - (hareMass / totalMass) * (-BOAT_LEN / 2);
		const shiftPx = initialBoatCenterX - boatCenterX;
		const shiftPercent = ((hareMass / totalMass) * 100).toFixed(1);

		// Параболическая траектория прыжка над банками лодки
		const arcHeight = 46 * Math.sin(Math.PI * progress);
		const hareY = WATER_Y - 26 - arcHeight;

		return {
			boatCenterX,
			initialBoatCenterX,
			hareX,
			hareY,
			shiftPx,
			shiftPercent,
			isFlying: progress > 0 && progress < 1
		};
	});

	function launchJump() {
		if (isPlaying) return;
		if (progress >= 0.99) progress = 0;
		isPlaying = true;

		let lastTime = performance.now();
		const duration = 1300; // мс

		function step(now) {
			const dt = now - lastTime;
			lastTime = now;
			progress = Math.min(1, progress + dt / duration);

			if (progress < 1 && isPlaying) {
				requestAnimationFrame(step);
			} else {
				isPlaying = false;
			}
		}

		requestAnimationFrame(step);
	}

	function reset() {
		isPlaying = false;
		progress = 0;
	}
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" onclick={launchJump} disabled={isPlaying}>
				{progress >= 0.99 ? '↻ Повторить прыжок' : '▶ Прыжок зайца'}
			</button>
			<button class="z-widget-btn" onclick={reset}>Сброс</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">Фаза: {(progress * 100).toFixed(0)}%</span>
			<input
				type="range"
				min="0"
				max="1"
				step="0.01"
				bind:value={progress}
				oninput={() => (isPlaying = false)}
			/>
		</label>

		<label class="z-widget-group">
			<span class="z-widget-label">Заяц: {hareMass} кг</span>
			<input type="range" min="1" max="20" step="1" bind:value={hareMass} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn" class:active={hareMass === 4} onclick={() => (hareMass = 4)}>
				Обычный (4 кг)
			</button>
			<button class="z-widget-btn" class:active={hareMass === 20} onclick={() => (hareMass = 20)}>
				Матёрый (20 кг)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 {W} {H}" class="z-widget-svg">
			<defs>
				<linearGradient id="waterGrad" x1="0" y1="0" x2="0" y2="1">
					<stop offset="0%" stop-color="var(--w-accent-cold)" stop-opacity="0.18" />
					<stop offset="100%" stop-color="var(--w-accent-cold)" stop-opacity="0.02" />
				</linearGradient>
			</defs>

			<!-- Водная гладь -->
			<rect x="0" y={WATER_Y} width={W} height={H - WATER_Y} fill="url(#waterGrad)" />
			<line
				x1="16"
				y1={WATER_Y}
				x2={W - 16}
				y2={WATER_Y}
				stroke="var(--w-accent-cold)"
				stroke-width="1.5"
				stroke-opacity="0.6"
			/>

			<!-- Призрачный контур стартового положения лодки -->
			<g opacity="0.28" transform="translate({physics.initialBoatCenterX}, {WATER_Y})">
				<path
					d="M -165,-16 L 155,-16 L 182,-24 L 152,14 L -145,14 Z"
					fill="none"
					stroke="var(--w-text-dim)"
					stroke-width="1.2"
					stroke-dasharray="4 3"
				/>
			</g>

			<!-- Подвижная группа: Лодка + Дед Мазай -->
			<g transform="translate({physics.boatCenterX}, {WATER_Y})">
				<!-- Корпус лодки -->
				<path
					d="M -165,-16 L 155,-16 L 182,-24 L 152,14 L -145,14 Z"
					fill="var(--w-bg-btn)"
					stroke="var(--w-text-muted)"
					stroke-width="2"
				/>
				<!-- Внутренний борт / скамьи -->
				<line x1="-110" y1="-16" x2="-110" y2="0" stroke="var(--w-border-control)" stroke-width="2" />
				<line x1="0" y1="-16" x2="0" y2="0" stroke="var(--w-border-control)" stroke-width="2" />
				<line x1="105" y1="-16" x2="105" y2="0" stroke="var(--w-border-control)" stroke-width="2" />

				<!-- Дед Мазай на корме -->
				<g transform="translate(-132, -16)">
					<!-- Тулуп -->
					<path d="M -12,0 L -8,-34 L 10,-34 L 14,0 Z" fill="var(--w-border-control)" />
					<!-- Голова и шапка -->
					<circle cx="1" cy="-42" r="8" fill="var(--w-text-body)" />
					<path d="M -8,-45 Q 1,-54 10,-45 Z" fill="var(--w-accent)" />
					<!-- Борода -->
					<path d="M -4,-39 Q 4,-24 10,-38 Z" fill="var(--w-text-main)" />
					<text x="0" y="28" fill="var(--w-text-dim)" font-size="10" text-anchor="middle">
						Мазай + лодка ({BOAT_MASS} кг)
					</text>
				</g>

				<!-- Стрелка отдачи лодки влево (показываем во время полёта) -->
				{#if physics.isFlying}
					<g transform="translate(0, 32)">
						<line x1="25" y1="0" x2="-25" y2="0" stroke="var(--w-accent-cold)" stroke-width="2" />
						<polygon points="-25,0 -17,-4 -17,4" fill="var(--w-accent-cold)" />
						<text x="0" y="14" fill="var(--w-accent-cold)" font-size="10" text-anchor="middle">
							Отдача лодки назад
						</text>
					</g>
				{/if}
			</g>

			<!-- Стрелка сдвига лодки относительно старта -->
			{#if physics.shiftPx > 2}
				<line
					x1={physics.initialBoatCenterX}
					y1={WATER_Y + 56}
					x2={physics.boatCenterX}
					y2={WATER_Y + 56}
					stroke="var(--w-accent-cold)"
					stroke-width="1.5"
				/>
				<text
					x={(physics.initialBoatCenterX + physics.boatCenterX) / 2}
					y={WATER_Y + 70}
					fill="var(--w-accent-cold)"
					font-size="10"
					text-anchor="middle"
				>
					Δx лодки
				</text>
			{/if}

			<!-- Заяц (прыгает с кормы на нос) -->
			<g transform="translate({physics.hareX}, {physics.hareY})">
				<!-- Туловище -->
				<ellipse cx="0" cy="0" rx="12" ry="8" fill="var(--w-accent)" />
				<!-- Голова -->
				<circle cx="10" cy="-6" r="6" fill="var(--w-accent)" />
				<!-- Уши -->
				<ellipse cx="7" cy="-16" rx="2.2" ry="7" transform="rotate(-15 7 -16)" fill="var(--w-accent)" />
				<ellipse cx="11" cy="-16" rx="2.2" ry="7" transform="rotate(5 11 -16)" fill="var(--w-accent)" />
				<!-- Хвостик -->
				<circle cx="-12" cy="-2" r="3" fill="var(--w-text-main)" />

				<!-- Вектор импульса зайца в полёте -->
				{#if physics.isFlying}
					<line x1="18" y1="-4" x2="48" y2="-4" stroke="var(--w-accent)" stroke-width="2" />
					<polygon points="48,-4 40,-8 40,0" fill="var(--w-accent)" />
				{/if}
			</g>

			<!-- Неподвижная ось общего центра масс -->
			<line
				x1={CM_X}
				y1="24"
				x2={CM_X}
				y2={H - 14}
				stroke="var(--w-accent-err)"
				stroke-width="1.5"
				stroke-dasharray="5 4"
			/>
			<circle cx={CM_X} cy={WATER_Y - 8} r="4.5" fill="var(--w-accent-err)" />
			<rect
				x={CM_X - 88}
				y="18"
				width="176"
				height="22"
				rx="4"
				fill="var(--w-bg-card)"
				stroke="var(--w-accent-err)"
				stroke-width="1"
			/>
			<text x={CM_X} y="33" fill="var(--w-accent-err)" font-size="11" font-weight="700" text-anchor="middle">
				ОБЩИЙ ЦЕНТР МАСС (Δx = 0)
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if progress === 0}
				Заяц сидит на корме у Мазая. Нажмите <b>«Прыжок зайца»</b> или потяните слайдер фазы, чтобы
				проследить за отдачей.
			{:else if progress < 1}
				Заяц летит вперёд, а лодка с Мазаем скользит назад. Сдвиг компенсирует друг друга — <b>центр
				масс неподвижен</b>.
			{:else}
				Заяц врезался в носовой борт и остановил лодку. Он переместился вперёд, лодка отъехала назад
				на <b>{physics.shiftPercent}%</b> своей длины, но общий <b>центр масс не сдвинулся</b>.
			{/if}
		</span>
	</div>
</div>
