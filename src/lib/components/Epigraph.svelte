<script>
    let { author = '', width = 25, breaks = true, children } = $props();
</script>

<div class="epigraph">
    <blockquote 
        class="epigraph__text" 
        class:breaks
        style="margin-left: {100 - width}%;"
    >
        {@render children()}
    </blockquote>
    
    {#if author}
        <footer class="epigraph__author">— {author}</footer>
    {/if}
</div>

<style>
    .epigraph {
        margin-left: auto;
        margin-bottom: 1.5em;
        text-align: right;
        font-style: italic;
    }

    .epigraph__text {
        text-align: left;
        margin: 0;
        padding: 0;
        border: none;
    }

    .epigraph__text.breaks {
        white-space: pre-line; /* Сохраняет переносы строк из исходного текста */
    }

    .epigraph__author {
        display: block;
        margin-top: 0.5em;
        font-style: normal;
        font-size: 0.8em;
        color: #555;
    }
</style>