<script>
	import '#lib/styles/widget.scss';

	// Состояние: 'calm' (спокойный вакуум), 'excited' (выбит электрон -> пара e- и e+), 'annihilated' (схлопнулись обратно)
	let stateMode = $state('calm');

	// Сетка уровней в океане Дирака (ниже -mc^2) через Array.from
	const rows = Array.from({ length: 4 }, (_, i) => i);
	const cols = Array.from({ length: 8 }, (_, i) => i);

	// Координаты ячейки, из которой выбивается электрон
	const HOLE_ROW = 0;
	const HOLE_COL = 4;

	function shootPhoton() {
		stateMode = 'excited';
	}

	function annihilate() {
		stateMode = 'annihilated';
		setTimeout(() => {
			if (stateMode === 'annihilated') stateMode = 'calm';
		}, 1200);
	}
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Опыт с вакуумом:</span>
			<button
				class="z-widget-btn"
				class:active={stateMode === 'calm'}
				onclick={() => (stateMode = 'calm')}
			>
				1. Спокойный вакуум
			</button>
			<button
				class="z-widget-btn"
				class:active={stateMode === 'excited'}
				onclick={shootPhoton}
			>
				2. Удар гамма-кванта (≥ 1.02 МэВ)
			</button>
			<button
				class="z-widget-btn"
				class:active={stateMode === 'annihilated'}
				disabled={stateMode !== 'excited'}
				onclick={annihilate}
			>
				3. Аннигиляция
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 360" class="z-widget-svg">
			<defs>
				<marker id="arrow" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-accent)" />
				</marker>
			</defs>

			<!-- Ось энергии слева -->
			<line x1="75" y1="335" x2="75" y2="25" stroke="var(--w-border-control)" stroke-width="1.5" />
			<polygon points="75,20 71,30 79,30" fill="var(--w-border-control)" />
			<text x="65" y="35" fill="var(--w-text-dim)" font-size="11" text-anchor="end">Энергия (E)</text>

			<!-- Уровень +mc^2 (порог обычного мира) -->
			<line x1="75" y1="125" x2="600" y2="125" stroke="var(--w-accent)" stroke-width="1.5" stroke-dasharray="5 3" />
			<text x="68" y="129" fill="var(--w-accent)" font-size="11" font-weight="700" text-anchor="end">+mc²</text>
			<text x="595" y="115" fill="var(--w-accent)" font-size="11" font-weight="700" text-anchor="end">
				НАШ МИР (E &gt; 0): свободные места
			</text>

			<!-- Запрещённая зона (щель 2mc^2) -->
			<rect x="76" y="126" width="524" height="78" fill="var(--w-border-widget)" opacity="0.25" />
			<text x="340" y="162" fill="var(--w-text-muted)" font-size="11" text-anchor="middle">
				Запрещённая энергетическая щель (ширина 2mc² ≈ 1.02 МэВ)
			</text>
			<text x="340" y="178" fill="var(--w-text-dim)" font-size="10" text-anchor="middle">
				Принцип Паули запрещает электронам падать в заполненный «суп»
			</text>

			<!-- Уровень -mc^2 (поверхность океана Дирака) -->
			<line x1="75" y1="205" x2="600" y2="205" stroke="var(--w-accent-cold)" stroke-width="1.5" stroke-dasharray="5 3" />
			<text x="68" y="209" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="end">-mc²</text>
			<text x="595" y="222" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="end">
				ОКЕАН ДИРАКА (E &lt; 0): все ячейки заняты
			</text>

			<!-- Заливка океана -->
			<rect x="76" y="206" width="524" height="130" fill="var(--w-accent-cold)" opacity="0.06" />

			<!-- Сетка электронов в Океане Дирака -->
			{#each rows as r}
				{#each cols as c}
					{@const cx = 125 + c * 60}
					{@const cy = 242 + r * 26}
					{@const isHole = stateMode === 'excited' && r === HOLE_ROW && c === HOLE_COL}

					{#if isHole}
						<!-- Дырка (позитрон) -->
						<circle
							cx={cx}
							cy={cy}
							r="9"
							fill="var(--w-bg-stage)"
							stroke="var(--w-accent-cold)"
							stroke-width="2"
							stroke-dasharray="3 2"
						/>
						<text x={cx} y={cy + 3.5} fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="middle">
							+
						</text>
						<text x={cx + 16} y={cy + 4} fill="var(--w-accent-cold)" font-size="11" font-weight="700">
							«Дырка» = Позитрон (e⁺)
						</text>
					{:else}
						<!-- Обычный скрытый электрон в море Дирака -->
						<circle cx={cx} cy={cy} r="7.5" fill="var(--w-text-dim)" opacity="0.45" />
						<text x={cx} y={cy + 3} fill="var(--w-bg-stage)" font-size="10" font-weight="700" text-anchor="middle">
							-
						</text>
					{/if}
				{/each}
			{/each}

			<!-- Визуализация вылетающего электрона при ударе фотона -->
			{#if stateMode === 'excited'}
				{@const hx = 125 + HOLE_COL * 60}
				{@const hy = 242 + HOLE_ROW * 26}

				<!-- Входящий фотон -->
				<line x1={hx - 95} y1="155" x2={hx} y2={hy} stroke="var(--w-text-main)" stroke-width="2" stroke-dasharray="4 3" />
				<text x={hx - 102} y="150" fill="var(--w-text-main)" font-size="11" text-anchor="end">
					Гамма-квант (γ)
				</text>

				<!-- Стрелка заброса электрона наверх -->
				<line x1={hx} y1={hy - 12} x2={hx} y2="88" stroke="var(--w-accent)" stroke-width="2" marker-end="url(#arrow)" />

				<!-- Родившийся реальный электрон в положительной зоне -->
				<circle cx={hx} cy="72" r="10" fill="var(--w-accent)" />
				<text x={hx} y="76" fill="var(--w-bg-stage)" font-size="12" font-weight="700" text-anchor="middle">
					-
				</text>
				<text x={hx + 16} y="76" fill="var(--w-accent)" font-size="11" font-weight="700">
					Рождённый электрон (e⁻)
				</text>
			{/if}

			<!-- Вспышка при аннигиляции -->
			{#if stateMode === 'annihilated'}
				{@const hx = 125 + HOLE_COL * 60}
				<circle cx={hx} cy="165" r="24" fill="var(--w-accent)" opacity="0.35" />
				<circle cx={hx} cy="165" r="12" fill="var(--w-text-main)" />
				<text x={hx + 32} y="169" fill="var(--w-text-main)" font-size="12" font-weight="700">
					Вспышка: 2 гамма-кванта!
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		{#if stateMode === 'calm'}
			<span>
				В «пустом» вакууме все отрицательные этажи плотно забиты невидимыми электронами. Сверху —
				пустота, снизу — плотный «суп», поэтому проваливаться некуда.
			</span>
		{:else if stateMode === 'excited'}
			<span>
				Фотон с энергией больше <b>1.02 МэВ</b> выбил один электрон из «супа» наверх. В нашем мире
				появились сразу две частицы: обычный электрон (e⁻) и пустой пузырёк в море (позитрон e⁺).
			</span>
		{:else}
			<span>
				Электрон упал обратно в пустую ячейку и закрыл дырку. Избыток энергии (2mc²) выплеснулся
				наружу в виде двух фотонов — произошла <b>аннигиляция</b>.
			</span>
		{/if}
	</div>
</div>
