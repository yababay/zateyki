<script>
	import '#lib/styles/widget.scss';

	// Режим: 'closed' (закрытая коробка Эйнштейна) | 'open' (фотонный двигатель без правой стенки)
	let boxMode = $state('closed');

	// Заряд батарейки в условных «фотонах» (максимум 10 порций ΔE)
	const MAX_CHARGES = 10;
	let leftCharges = $state(10);   // сколько порций ΔE осталось в левой батарейке
	let rightHeat = $state(0);      // сколько порций ΔE поглотила правая стенка
	let escapedPhotons = $state(0); // сколько фотонов улетело в космос в открытом режиме

	// Анимация летящего фотона или обратного тока по проводу
	let animType = $state('idle'); // 'idle' | 'photon' | 'wire'
	let animProgress = $state(0);

	// Точная релятивистская масс-модель (учитывает массу самой энергии в батарейке!)
	const SHELL_MASS = 15; // масса пустого корпуса коробки (в единицах Δm)
	const BOX_LEN = 260;   // длина коробки (px)
	const CM_X = 320;      // неподвижная координата общего центра масс

	let stateCalc = $derived.by(() => {
		const totalSystemMass = SHELL_MASS + MAX_CHARGES;

		// Эффективное распределение зарядов с учётом текущего полёта
		let effLeft = leftCharges;
		let effRight = rightHeat;
		let effEscaped = escapedPhotons;
		let inFlightPos = 0; // координата летящего фотона относительно левой стенки

		if (animType === 'photon') {
			effLeft -= 1;
			if (boxMode === 'closed') {
				inFlightPos = animProgress * BOX_LEN;
			} else {
				inFlightPos = animProgress * (BOX_LEN + 260);
			}
		} else if (animType === 'wire') {
			// Обратный переток всей накопленной энергии по медному проводу
			const transferred = rightHeat * animProgress;
			effRight = rightHeat - transferred;
			effLeft = leftCharges + transferred;
		}

		// Находим положение левой стенки коробки из строгого закона сохранения центра масс:
		// SHELL_MASS * (xL + L/2) + effLeft * xL + effRight * (xL + L) + [фотон] + [улетевшие] = totalSystemMass * CM_X
		let flightTerm = animType === 'photon' ? inFlightPos : 0;
		// Каждый улетевший в открытый космос фотон ушёл далеко вправо (моделируем эквивалентный унос импульса)
		let escapedTerm = effEscaped * (BOX_LEN + 180);

		const leftWallX =
			(totalSystemMass * CM_X -
				SHELL_MASS * (BOX_LEN / 2) -
				effRight * BOX_LEN -
				flightTerm -
				escapedTerm) /
			totalSystemMass;

		// Начальное положение левой стенки (когда все 10 зарядов в батарейке слева)
		const initialLeftWallX =
			(totalSystemMass * CM_X - SHELL_MASS * (BOX_LEN / 2)) / totalSystemMass;

		const shiftPx = initialLeftWallX - leftWallX;
		const photonX = leftWallX + inFlightPos;

		return {
			leftWallX,
			initialLeftWallX,
			shiftPx,
			photonX,
			effLeft,
			effRight,
			effEscaped
		};
	});

	function firePhoton() {
		if (animType !== 'idle' || leftCharges <= 0) return;
		animType = 'photon';
		animProgress = 0;

		let last = performance.now();
		const duration = boxMode === 'closed' ? 850 : 1100;

		function tick(now) {
			const dt = now - last;
			last = now;
			animProgress = Math.min(1, animProgress + dt / duration);

			if (animProgress < 1) {
				requestAnimationFrame(tick);
			} else {
				leftCharges -= 1;
				if (boxMode === 'closed') rightHeat += 1;
				else escapedPhotons += 1;
				animType = 'idle';
				animProgress = 0;
			}
		}
		requestAnimationFrame(tick);
	}

	function returnViaWire() {
		if (animType !== 'idle' || rightHeat <= 0 || boxMode !== 'closed') return;
		animType = 'wire';
		animProgress = 0;

		let last = performance.now();
		const duration = 1100;

		function tick(now) {
			const dt = now - last;
			last = now;
			animProgress = Math.min(1, animProgress + dt / duration);

			if (animProgress < 1) {
				requestAnimationFrame(tick);
			} else {
				leftCharges += rightHeat;
				rightHeat = 0;
				animType = 'idle';
				animProgress = 0;
			}
		}
		requestAnimationFrame(tick);
	}

	function switchMode(newMode) {
		animType = 'idle';
		animProgress = 0;
		boxMode = newMode;
		leftCharges = MAX_CHARGES;
		rightHeat = 0;
		escapedPhotons = 0;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={boxMode === 'closed'}
				onclick={() => switchMode('closed')}
			>
				📦 Закрытая коробка
			</button>
			<button
				class="z-widget-btn"
				class:active={boxMode === 'open'}
				onclick={() => switchMode('open')}
			>
				🚀 Без правой стенки (фотонный двигатель)
			</button>
		</div>

		<div class="z-widget-group">
			<button
				class="z-widget-btn play-btn"
				onclick={firePhoton}
				disabled={animType !== 'idle' || leftCharges <= 0}
			>
				⚡ Выстрел фотона ({leftCharges}/{MAX_CHARGES})
			</button>

			{#if boxMode === 'closed'}
				<button
					class="z-widget-btn"
					onclick={returnViaWire}
					disabled={animType !== 'idle' || rightHeat <= 0}
				>
					🔌 Вернуть по проводу
				</button>
			{/if}

			<button class="z-widget-btn" onclick={() => switchMode(boxMode)}>Сброс</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 280" class="z-widget-svg">
			<!-- Призрачный контур стартового положения коробки -->
			<rect
				x={stateCalc.initialLeftWallX}
				y="92"
				width={BOX_LEN}
				height="96"
				fill="none"
				stroke="var(--w-text-dim)"
				stroke-width="1.2"
				stroke-dasharray="4 3"
				opacity="0.35"
			/>

			<!-- Корпус коробки Эйнштейна -->
			<g transform="translate({stateCalc.leftWallX}, 92)">
				<!-- Верхняя и нижняя стенки -->
				<line x1="0" y1="0" x2={BOX_LEN} y2="0" stroke="var(--w-text-muted)" stroke-width="3" />
				<line x1="0" y1="96" x2={BOX_LEN} y2="96" stroke="var(--w-text-muted)" stroke-width="3" />

				<!-- Медный провод сверху (в закрытом режиме) -->
				{#if boxMode === 'closed'}
					<path
						d="M 10,0 L 10,-14 L {BOX_LEN - 10},-14 L {BOX_LEN - 10},0"
						fill="none"
						stroke={animType === 'wire' ? 'var(--w-accent)' : 'var(--w-border-control)'}
						stroke-width={animType === 'wire' ? '2.5' : '1.5'}
						stroke-dasharray={animType === 'wire' ? '5 3' : 'none'}
					/>
					<text x={BOX_LEN / 2} y="-20" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
						Медный провод для возврата энергии
					</text>
				{/if}

				<!-- Левая стенка + батарейка + светодиод -->
				<rect x="-6" y="0" width="8" height="96" fill="var(--w-text-main)" />
				<!-- Индикатор заряда/массы батарейки слева -->
				<rect
					x="-34"
					y={96 - (stateCalc.effLeft / MAX_CHARGES) * 80}
					width="22"
					height={(stateCalc.effLeft / MAX_CHARGES) * 80}
					rx="2"
					fill="var(--w-accent-cold)"
				/>
				<rect x="-34" y="16" width="22" height="80" rx="2" fill="none" stroke="var(--w-accent-cold)" />
				<text x="-23" y="112" fill="var(--w-accent-cold)" font-size="9.5" text-anchor="middle">
					Батарея: {stateCalc.effLeft.toFixed(1)} Δm
				</text>

				<!-- Светодиод -->
				<polygon points="2,42 12,48 2,54" fill="var(--w-accent)" />

				<!-- Правая стенка (бархат или открытый космос) -->
				{#if boxMode === 'closed'}
					<rect x={BOX_LEN - 4} y="0" width="8" height="96" fill="var(--w-accent-err)" opacity="0.85" />
					<!-- Столбик накопленной тепловой массы справа -->
					<rect
						x={BOX_LEN + 10}
						y={96 - (stateCalc.effRight / MAX_CHARGES) * 80}
						width="22"
						height={(stateCalc.effRight / MAX_CHARGES) * 80}
						rx="2"
						fill="var(--w-accent-err)"
					/>
					<rect x={BOX_LEN + 10} y="16" width="22" height="80" rx="2" fill="none" stroke="var(--w-accent-err)" />
					<text x={BOX_LEN + 21} y="112" fill="var(--w-accent-err)" font-size="9.5" text-anchor="middle">
						Тепло: {stateCalc.effRight.toFixed(1)} Δm
					</text>
				{:else}
					<text x={BOX_LEN + 8} y="52" fill="var(--w-text-dim)" font-size="10">
						Открытый люк →
					</text>
				{/if}

				<!-- Размерная стрелка длины L -->
				<line x1="0" y1="126" x2={BOX_LEN} y2="126" stroke="var(--w-text-dim)" stroke-width="1" />
				<text x={BOX_LEN / 2} y="139" fill="var(--w-text-dim)" font-size="10" text-anchor="middle">
					Длина коробки L (время полёта t = L / c)
				</text>
			</g>

			<!-- Летящий фотон -->
			{#if animType === 'photon'}
				<g transform="translate({stateCalc.photonX}, 140)">
					<path
						d="M -28,0 Q -22,-7 -16,0 T -4,0 T 8,0"
						fill="none"
						stroke="var(--w-accent)"
						stroke-width="2.5"
					/>
					<polygon points="14,0 6,-4 6,4" fill="var(--w-accent)" />
					<text x="-8" y="-12" fill="var(--w-accent)" font-size="9.5" font-weight="700" text-anchor="middle">
						Фотон (p = ΔE/c)
					</text>
				</g>
			{/if}

			<!-- Неподвижная ось общего центра масс -->
			<line
				x1={CM_X}
				y1="22"
				x2={CM_X}
				y2="255"
				stroke="var(--w-accent-err)"
				stroke-width="1.5"
				stroke-dasharray="5 4"
			/>
			<rect
				x={CM_X - 88}
				y="14"
				width="176"
				height="22"
				rx="4"
				fill="var(--w-bg-card)"
				stroke="var(--w-accent-err)"
			/>
			<text x={CM_X} y="29" fill="var(--w-accent-err)" font-size="10.5" font-weight="700" text-anchor="middle">
				ОБЩИЙ ЦЕНТР МАСС (Δx = 0)
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if boxMode === 'closed'}
				Сделано выстрелов: <b>{MAX_CHARGES - leftCharges}</b>. Коробка сдвинулась влево на
				<b>{stateCalc.shiftPx.toFixed(1)} пкс</b> (всегда меньше длины L!), потому что масса
				<b>Δm = ΔE/c²</b> перетекла с батарейки в тепло на правом торце. Центр масс неподвижен.
			{:else}
				Улетело в космос фотонов: <b>{escapedPhotons}</b>. Коробка летит влево как фотонная ракета на
				<b>{stateCalc.shiftPx.toFixed(1)} пкс</b> — общий центр масс системы «ракета + свет» остался на месте!
			{/if}
		</span>
	</div>
</div>
