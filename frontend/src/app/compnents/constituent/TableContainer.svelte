<script>
  export let rowLength = 7;
</script>

<table style="--rowLength: {rowLength}" id="table-holder">
  <slot />
</table>

<style>
  :global(#table-holder td) {
    max-width: 120px;
    overflow-x: scroll;
    border-right: 0.5px solid black;
  }
  :global(#table-holder tr:nth-child(even) td) {
    background-color: var(--BackTone1);
  }
  #table-holder {
    width: 95%;
    margin-left: 2%;
    margin-right: 2%;
    display: grid;
    grid-template-columns: repeat(var(--rowLength), 1fr);
    column-fill: balance;
    grid-auto-rows: max-content;
    flex-direction: column;
  }
  :global(#table-holder th) {
    text-align: left;
  }
  :global(#table-holder tbody td) {
  }
  :global(#table-holder tr) {
  }

  :global(#table-holder td) {
    text-align: left;
    align-content: center;
    min-width: 100%;
  }

  :global(#table-holder td *) {
    margin-top: auto;
    margin-bottom: auto;
    width: 100%;
  }
  :global(#table-holder tbody, #table-holder thead) {
    display: contents;
  }
  :global(#table-holder tr) {
    display: contents;
  }
</style>
