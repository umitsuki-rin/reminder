module.exports = {
  content: [
    './app/views/**/*.html.erb',
    './app/views/**/*.html.slim',
    './app/helpers/**/*.rb',
    './app/assets/stylesheets/**/*.css',
    './app/javascript/**/*.js',
    './node_modules/flowbite/**/*.js'
  ],
  plugins: [
    require('flowbite/plugin')
  ],
  theme: {
    extend: {
      colors: {
        'beige-100': '#EAE6DE',
        'beige-200': '#DDD7CA',
        'dull-blue-50': '#CDCDDC',
        'dull-blue-100': '#BEBECD',
        'dull-blue-200': '#515491',
      },
    }
  }
}
